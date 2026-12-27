extends RefCounted
## Six permanent station counters and the market's two additional vendors.
## Stable per-run decks deal a distinct pair of cards and relic to each.
const Items=preload("res://items.gd")
const Pool=preload("res://combat/card_pool.gd")
const Program=preload("res://combat/weapon_program.gd")
const BASIC_PRICE=2
const ADVANCED_PRICE=3
const RELIC_PRICE=4
const RELICS={
	"A1":{"name":"司机的尖嘴钳","tip":"每个缓滞场拆掉的第一发敌弹提供 2 枚电芯。同一敌人每局只提供一次。","icon":preload("res://ui/collectibles/a1_pliers.png")},
	"A2":{"name":"双路转接头","tip":"引导弹直击差 1 点就能击倒目标时，自动消耗 1 枚电芯补足伤害。","icon":preload("res://ui/collectibles/a2_splitter.png")},
	"A3":{"name":"磨短的撬棍","tip":"挥锤打断预警时，目标周围 3 米内其他可见敌人受 1 点物理伤害。每锤一次。","icon":preload("res://ui/collectibles/a3_crowbar.png")},
	"A4":{"name":"失谐线圈","tip":"震荡击中自己缓滞场内的敌人时，基础法术伤害增加 2 点。","icon":preload("res://ui/collectibles/a4_coil.png")},
	"B2":{"name":"半壶淡盐水","tip":"清空一个站区时恢复 26 点体力并解除力竭，冲刺冷却不变。","icon":preload("res://ui/collectibles/b2_canteen.png")},
	"B5":{"name":"急救包快拆扣","tip":"承受致命伤害时自动消耗 1 个随身急救包，保留 1 点生命。每阶段一次。","icon":preload("res://ui/collectibles/b5_buckle.png")},
	"C1":{"name":"清障计件单","tip":"从购入起，在同一站清空 3 个不同区域，额外获得 2 金币。每站一次。","icon":preload("res://ui/collectibles/c1_work_order.png")},
	"C5":{"name":"旧芯片收购单","tip":"满级技能的重复芯片可换 3 金币。每站每阶段首次生效。","icon":preload("res://ui/collectibles/c5_chip_order.png")}
}

static func stock(run_seed:int, station:int, counter:String, dealer:int) -> Array:
	var offers=Items.counter_stock(run_seed,station,counter,dealer)
	for offer in offers:
		offer.kind="装备" if offer.item is Items.ItemEffect else "补给"
		offer.title=offer.item.title
		offer.desc=offer.item.desc
	var index:int={"shop":station,"shop_alt":6,"dealer":7}[counter]
	for price in [BASIC_PRICE,ADVANCED_PRICE]:
		var deck=Pool.BASIC if price==BASIC_PRICE else Pool.ADVANCED
		var key=Pool.order(run_seed,"store/cards/%d"%price,deck)[index]
		var card=Program.CARDS[key]
		var desc=card.tip
		if card.type==Program.TEST: desc+="。成立时追加支路，主路照常执行。"
		offers.append({"kind":"卡牌","card":key,"price":price,"title":card.name,"desc":desc,
			"receipt":"shop/%d/%s/%d"%[station,counter,price]})
	var id=Pool.order(run_seed,"store/relics",RELICS.keys())[index]
	offers.append({"kind":"藏品","relic":id,"price":RELIC_PRICE,"title":RELICS[id].name,"desc":RELICS[id].tip})
	return offers

static func unavailable(g,offer:Dictionary) -> String:
	var p=g.battle.local_actor
	match offer.kind:
		"装备":
			if g.counter_key() in g.sold_gear: return "已售罄"
			if offer.item.id in g.loadout.gear: return "已装备"
		"卡牌":
			if p.training: return "全卡试玩"
			if p.claimed.has(offer.receipt): return "已售罄"
		"藏品":
			if p.relics.has(offer.relic): return "已售罄"
	if g.coins<offer.price: return "还差 %d 金币"%(offer.price-g.coins)
	return ""

static func buy(g,offer:Dictionary) -> String:
	var problem=unavailable(g,offer)
	if problem!="": return problem
	if offer.kind=="卡牌":
		if g.battle.rules.acquire_card(g.Battlefield.LOCAL_ID,offer.card,offer.receipt,offer.price).is_empty():
			return "本次未成交"
	else:
		g.coins-=offer.price
		if offer.kind=="藏品":
			g.battle.local_actor.relics[offer.relic]={}
		else:
			if offer.kind=="装备": g.sold_gear.append(g.counter_key())
			offer.item.grant(g)
	return "已购买  "+offer.title+"    /    -%d 金币"%offer.price
