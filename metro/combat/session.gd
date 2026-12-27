extends RefCounted
## Authority-side rules. The world supplies trusted cast checks, never client hit reports.
## Snapshots and emitted events contain values only, no scene or input references.
signal resolved(event: Dictionary)

const Crew = preload("res://crew.gd")
const Program = preload("res://combat/weapon_program.gd")
const CardPool = preload("res://combat/card_pool.gd")
const Bestiary = preload("res://combat/bestiary.gd")
const Items = preload("res://items.gd")
const BASE_HP = 50
const START_CELLS = 3
const SKILLS = ["pulse", "slow", "heal"]
const NAMES = ["震荡", "缓滞场", "应急修复"]
const COST = {"pulse":1, "slow":1, "heal":2}
const COOLDOWN = {"pulse":0.6, "slow":3.0, "heal":6.0}
# Pulse and healing use health points. The slow field uses seconds.
const SKILL_POWER = {"pulse":[20,30,40], "slow":[3,4,5], "heal":[20,30,40]}
const MODULES = ["标准", "快充", "扩容", "余振", "汲取"]
const INFO = ["每 5 秒恢复 1 点技力", "每 3 秒恢复 1 点技力", "上限提高至 3 点，每 5 秒恢复 1 点",
	"每 5 秒恢复 1 点，每第 4 次额外恢复 1 点", "停止自然恢复，普攻命中恢复 1 点，群击计一次"]
const TYPES = Bestiary.TYPES
const RESISTS = [
	Bestiary.BOOK.rush, Bestiary.BOOK.scrap, Bestiary.BOOK.arc
]
const PULSE_RADIUS = 5.5
const FIELD_RADIUS = 6.0
const GUN_RANGE = 15.0
const GUN_DELAY = Program.FRAMES.gun.delay
const HAMMER_DELAY = Program.FRAMES.hammer.delay
var _actors := {}
var _hammer_points := {}
var _serial := 0

func register_actor(id:int, life:int=BASE_HP) -> bool:
	if id <= 0 or _actors.has(id): return false
	_actors[id] = {
		"id":id, "seq":0, "weapon":"hammer", "module":0, "member":-1,
		"gun_frame":"gun", "kits":Program.defaults(), "charm":0, "faulted":{},
		"training":false, "inventory":CardPool.START.duplicate(), "claimed":{}, "relics":{},
		"cells":START_CELLS, "points":2, "capacity":2, "elapsed":0.0, "interval":5.0, "cycles":0,
		"level":{"pulse":1,"slow":1,"heal":1},
		"cd":{"pulse":0.0,"slow":0.0,"heal":0.0,"basic":0.0},
		"hp":life, "max_hp":life, "kills":0, "coins":0
	}
	return true

# The host commits the preview once, before the first gameplay command.
func deploy(id:int, member:int, weapon:int, training:=false) -> bool:
	if not _actors.has(id) or member<0 or member>=Crew.ROLES.size():return false
	if weapon<0 or weapon>=Crew.WEAPONS.size():return false
	var p:Dictionary=_actors[id]
	if p.member!=-1 or p.seq!=0 or p.hp<=0:return false
	p.member=member
	p.weapon=Crew.WEAPONS[weapon]
	p.training=training
	if training:
		p.kits=Program.defaults(true)
		for key in Program.CARDS: p.inventory[key]=1
	_emit(id,"deploy",{"member":member,"weapon":p.weapon,"training":training})
	return true

# Only the authority's world adapter holds this live reference. UI, replay
# and network recipients must use snapshot() so they cannot mutate balances.
func bind_authority(id:int) -> Dictionary:
	return _actors[id]

func snapshot(id:int) -> Dictionary:
	return _actors.get(id,{}).duplicate(true)

func _emit(id:int, kind:String, data:Dictionary) -> Dictionary:
	_serial += 1
	var event = {"actor_id":id, "event_id":_serial, "type":kind}
	event.merge(data)
	resolved.emit(event.duplicate(true))
	return event

func advance(dt:float):
	if dt <= 0: return
	for p in _actors.values():
		for key in p.cd:
			p.cd[key] = maxf(0.0, p.cd[key]-dt)
		if p.module == 4 or p.points >= p.capacity: continue
		p.elapsed += dt
		while p.elapsed >= p.interval and p.points < p.capacity:
			p.elapsed -= p.interval
			p.cycles += 1
			p.points = mini(p.capacity, p.points + (2 if p.module==3 and p.cycles%4==0 else 1))
		if p.points == p.capacity: p.elapsed = 0.0

func _reject(reason:String) -> Dictionary:
	return {"ok":false, "reason":reason}

# The transport should bind id to the authenticated peer. Only seq, op and
# choice are input. The host builds checks from its own simulation.
func submit(id:int, seq:int, op:String, choice:int=-1, checks:Dictionary={}) -> Dictionary:
	if not _actors.has(id): return _reject("未知玩家")
	var p:Dictionary = _actors[id]
	if seq <= p.seq: return _reject("重复指令")
	p.seq = seq
	if p.hp<=0: return _reject("玩家已倒下")
	if checks.get("busy",false): return _reject("动作尚未结束")
	var result = {"ok":true, "op":op, "seq":seq}
	if op == "module":
		if not checks.get("at_bench",false) or choice<0 or choice>=MODULES.size():
			return _reject("需在安全车厢整理台调整")
		if p.module != choice:
			p.module = choice
			p.capacity = 3 if choice==2 else 2
			p.interval = 3.0 if choice==1 else 5.0
			p.points = mini(p.capacity,p.points)
			p.elapsed = 0.0
			p.cycles = 0
		result.choice = choice
	elif op=="equip":
		if not checks.get("editing",false) or choice<0 or choice>=Program.WEAPONS.size():
			return _reject("请选择武器")
		var kits = checks.get("kits",{})
		var charm = checks.get("charm",-1)
		if not kits is Dictionary or kits.size()!=Program.WEAPONS.size() or not charm is int or charm<0 or charm>=Program.CHARMS.size():
			return _reject("装配无效")
		for frame in Program.WEAPONS:
			if not kits.get(frame) is Dictionary or not Program.valid(frame,kits[frame]):
				return _reject("槽位与卡牌不匹配")
		var missing=CardPool.shortage(p,kits)
		if missing!="": return _reject(Program.CARDS[missing].name+"数量不足")
		for frame in Program.WEAPONS:
			p.kits[frame] = {"slots":kits[frame].slots.duplicate(),"sockets":kits[frame].sockets.duplicate()}
		p.charm = charm
		var chosen = Program.WEAPONS[choice]
		if chosen!="hammer": p.gun_frame = chosen
		p.weapon = "hammer" if chosen=="hammer" else "gun"
		result.frame = chosen
		result.charm = charm
		result.kits = p.kits.duplicate(true)
	elif op in ["hammer","gun"]:
		p.weapon = op
	elif op in ["basic","amplify"]:
		if op=="amplify":
			if p.weapon!="hammer": return _reject("需要装备维修锤")
			if p.cells<=0: return _reject("电芯不足")
		if p.cd.basic>0: return _reject("普攻冷却中")
		var frame:String = "hammer" if p.weapon=="hammer" else p.gun_frame
		p.cd.basic = Program.FRAMES[frame].delay
		result.weapon = p.weapon
		if p.weapon=="gun": result.program = _execute(p,frame,p.points)
		else: _hammer_points[id] = p.points
	elif SKILLS.has(op):
		if p.cd[op]>0: return _reject("还需 %.1f 秒"%p.cd[op])
		if p.points<COST[op]: return _reject("技力不足 · 需要 %d 点"%COST[op])
		if op=="heal" and p.hp>=p.max_hp: return _reject("生命已满")
		if op=="pulse" and not checks.get("target",false): return _reject("震荡范围内没有可命中的敌人")
		p.points -= COST[op]
		p.cd[op] = COOLDOWN[op]
		result.power = skill_power(op,p.level[op])
		if op=="heal":
			result.restored = mini(p.max_hp-p.hp,result.power)
			p.hp += result.restored
	else:
		return _reject("未知动作")
	result.points = p.points
	return _emit(id,"action",result)

func _execute(p:Dictionary, frame:String, start_points:int) -> Dictionary:
	# Conditions see the SP at button press, even if a recharge or drain
	# occurred during wind-up. Commit only this attack's net cost at contact.
	var input = p
	if start_points!=p.points:
		input = p.duplicate()
		input.points = start_points
	var program = Program.new().run(frame,p.kits[frame],input,p.charm)
	p.points = maxi(0,p.points-(start_points-program.points))
	p.faulted[frame] = not program.errors.is_empty()
	p.cd.basic += program.extra_delay
	return program

func cancel_hammer(id:int):
	_hammer_points.erase(id)

# Direct contacts in the combat previews have no preceding player input.
func hammer_contact(id:int) -> Dictionary:
	var start:int = _hammer_points.get(id,_actors[id].points)
	cancel_hammer(id)
	var program = _execute(_actors[id],"hammer",start)
	_emit(id,"contact",{"program":program,"weapon":"hammer"})
	return program

func basic_landed(id:int):
	if not _actors.has(id): return
	var p:Dictionary = _actors[id]
	if p.module==4: p.points = mini(p.capacity,p.points+1)

# Only world-validated clears, chest choices and shop offers issue receipts.
func acquire_card(id:int,key:String,source:String,price:=0) -> Dictionary:
	if not _actors.has(id) or not Program.CARDS.has(key) or source=="" or price<0: return {}
	var p:Dictionary=_actors[id]
	if p.training or p.hp<=0 or p.claimed.has(source) or p.coins<price: return {}
	p.coins-=price
	p.claimed[source]=key
	p.inventory[key]=p.inventory.get(key,0)+1
	return _emit(id,"card",{"key":key,"source":source,"total":p.inventory[key],"price":price})

func award_chip(id:int, skill:String, cleared_zone:=false) -> Dictionary:
	if not _actors.has(id) or not SKILLS.has(skill): return {}
	var levels:Dictionary = _actors[id].level
	var bonus:int = int(levels[skill]>=3)
	levels[skill] = mini(3,levels[skill]+1)
	_actors[id].coins += bonus
	var p:Dictionary=_actors[id]
	var restored:=0
	if cleared_zone and p.member==Crew.Member.YUZHI and p.hp>0 and p.hp<p.max_hp:
		restored=mini(Crew.CLEAR_HEAL,p.max_hp-p.hp)
		p.hp+=restored
	return _emit(id,"chip",{"skill":skill,"level":levels[skill],"coins":bonus,"restored":restored})

func hurt_actor(id:int, attacker:String, amount:int, drain:=0) -> Dictionary:
	if not _actors.has(id) or amount<=0: return {}
	var p:Dictionary = _actors[id]
	if p.hp<=0: return {}
	p.hp = maxi(0,p.hp-amount)
	var lost=clampi(drain,0,p.points)
	p.points-=lost
	return _emit(id,"hurt",{"attacker_id":attacker,"amount":amount,"hp":p.hp,"lethal":p.hp==0,"drained":lost})

static func skill_power(op:String, level:int) -> int:
	return SKILL_POWER[op][level-1]

static func hammer_power(base:int, loadout_damage:int, bonus:int) -> int:
	return base + (loadout_damage-Items.HAMMER_BASE) + bonus

static func projectile_power(base:int, card:String, kind:int, fan:bool) -> int:
	if card=="guide" and kind==Bestiary.ENERGY: base+=20
	return half_power(base) if fan else base

static func half_power(base:int) -> int:
	# At whole tens, rounding half of a nonnegative integer is ceil(n / 2).
	return after_resist(base,50)

# Preserve the original breakpoints, including the floor after flat armor.
# Armor is measured in individual points and applies after resistance.
static func _damage_at_tens(tens:int, resist:int, armor:int) -> int:
	if tens==0: return 0
	var resisted=roundi(tens*(100-resist)/100.0)*10
	return maxi(10,resisted-armor)

static func after_resist(base:int, resist:int, armor:=0) -> int:
	if base<=0: return 0
	if resist==0 and armor==0: return base
	var tens=floori(base/10.0)
	var lower=_damage_at_tens(tens,resist,armor)
	var remainder=base%10
	if remainder==0: return lower
	var upper=_damage_at_tens(tens+1,resist,armor)
	return roundi(lerpf(lower,upper,remainder/10.0))

# The world owns one canonical health record per live target. A dead target
# cannot pay out a second time even if two projectiles land on the same tick.
func damage(id:int, target:Dictionary, base:int, source:String, school:String="", card:String="") -> Dictionary:
	if not _actors.has(id) or base<=0 or target.hp<=0: return {}
	if source not in ["hammer","gun","pulse"]: return {}
	if school=="":
		school = "physical" if source=="hammer" else "magic"
		# A bare gun hit is the original, unmodified guide round.
		if source=="gun":
			card="guide"
			base=projectile_power(base,card,target.kind,false)
	if school not in ["physical","magic","true"]: return {}
	var resist:int = 0 if school=="true" else target.get("resists",RESISTS[target.kind])[school]
	var armor = 0 if school=="true" else Bestiary.armor(target)
	var amount = base if school=="true" else after_resist(base,resist,armor)
	target.hp = maxi(0,target.hp-amount)
	var lethal:bool = target.hp==0
	var recovered:=0
	if lethal:
		var p:Dictionary=_actors[id]
		p.kills += 1
		p.coins += 1
		if p.member==Crew.Member.LIN and p.kills%2==0 and p.points<p.capacity:
			p.points+=1
			if p.points==p.capacity:p.elapsed=0.0
			recovered=1
	return _emit(id,"damage",{"target_id":target.combat_id,"source":source,
		"school":school,"card":card,"base":base,"resist":resist,"armor":armor,
		"amount":amount,"hp":target.hp,"lethal":lethal,"coins":int(lethal),"recovered":recovered})
