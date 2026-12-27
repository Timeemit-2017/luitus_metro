extends RefCounted
## Six permanent station counters and the market's two additional vendors.
## Seven cabinets sell one relic each. The merchant uses that slot for an extra card.
const Items=preload("res://items.gd")
const Pool=preload("res://combat/card_pool.gd")
const Program=preload("res://combat/weapon_program.gd")
const BASIC_PRICE=2
const ADVANCED_PRICE=3
const RELIC_PRICE=4
const Effects=preload("res://combat/relic_effects.gd")
static var RELICS={
	"A1":{"name":"司机的尖嘴钳","tip":"每个缓滞场消除首枚敌弹时，获得 %d 枚强击电芯。每个敌人每局仅提供一次。"%Effects.A1_CELLS,"icon":preload("res://ui/collectibles/a1_pliers.png")},
	"A3":{"name":"磨短的撬棍","tip":"挥锤打断前摇时，对目标周围 %d 米内无遮挡的其他敌人造成 %d 点基础物理伤害。每锤限一次。"%[Effects.A3_RADIUS,Effects.A3_DAMAGE],"icon":preload("res://ui/collectibles/a3_crowbar.png")},
	"A4":{"name":"失谐线圈","tip":"震荡命中自己缓滞场内的敌人时，对该敌人的基础法术伤害增加 %d 点。"%Effects.A4_BONUS,"icon":preload("res://ui/collectibles/a4_coil.png")},
	"B2":{"name":"半壶淡盐水","tip":"清区时恢复 %d 点体力并解除力竭。冲刺冷却时间不变。"%Effects.B2_STAMINA,"icon":preload("res://ui/collectibles/b2_canteen.png")},
	"B5":{"name":"急救包快拆扣","tip":"受到致命伤害时，自动消耗 1 个随身急救包，保留最多 %d 点生命。每个夜班阶段限一次。"%Effects.B5_RETAIN,"icon":preload("res://ui/collectibles/b5_buckle.png")},
	"C1":{"name":"清障计件单","tip":"购入后，在同一站清空 %d 个不同区域时，额外获得 %d 金币。每站限一次。"%[Effects.C1_ZONES,Effects.C1_COINS],"icon":preload("res://ui/collectibles/c1_work_order.png")},
	"C5":{"name":"旧芯片收购单","tip":"获得满级技能的重复技能芯片时，折价从 1 金币提高至 %d 金币。每站每个夜班阶段限一次。"%(1+Effects.C5_BONUS),"icon":preload("res://ui/collectibles/c5_chip_order.png")}
}

static func stock(run_seed:int, station:int, counter:String, dealer:int) -> Array:
	var merchant=counter=="dealer"
	var offers=Items.dealer_stock(run_seed,station,dealer) if merchant else Items.cabinet_stock(run_seed,station,counter=="shop_alt")
	for offer in offers:
		offer.kind="装备" if offer.item is Items.ItemEffect else "补给"
		offer.title=offer.item.title
		offer.desc=offer.item.desc
	var index:int={"shop":station,"shop_alt":6,"dealer":7}[counter]
	var prices=[BASIC_PRICE,ADVANCED_PRICE]
	if merchant:prices.append(ADVANCED_PRICE)
	for i in prices.size():
		var price=prices[i]
		var deck=Pool.BASIC if price==BASIC_PRICE else Pool.ADVANCED
		var draw=8 if i==2 else index
		var key=Pool.order(run_seed,"store/cards/%d"%price,deck)[draw]
		var card=Program.CARDS[key]
		var desc=card.tip
		if card.type==Program.TEST: desc+="。成立时执行对应支路。"
		offers.append({"kind":"卡牌","card":key,"price":price,"title":card.name,"desc":desc,
			"receipt":"shop/%d/%s/%d"%[station,counter,i]})
	if merchant:return offers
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
