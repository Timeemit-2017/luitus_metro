extends RefCounted
## Browse the complete catalog separately from the player's available inventory.
const Catalog=preload("res://ui/relic_catalog.gd")
const Market=preload("res://market.gd")
const Armory=preload("res://ui/armory.gd")
const IconFrames=preload("res://ui/icon_frames.gd")
const Pool=preload("res://combat/card_pool.gd")
const Program=preload("res://combat/weapon_program.gd")
const COLUMNS=5
const PANEL=Color("101e27")
const TILE=Color("132531")
const LINE=Color("344b59")
const VIOLET=Color("d6b0ff")
const TIPS={
	Program.VERB:"放入普通槽直接攻击，或放在条件牌下方的小槽中，等条件成立再出手。",
	Program.MOD:"装在要强化的攻击之前。把它放在条件牌前，只强化条件成立时追加的那一段。",
	Program.TEST:"在下方小槽装入攻击牌。条件成立时追加这段攻击。装在道岔枪首槽时，控制上路，下路仍会执行。",
	Program.LOOP:"放在要重复的牌之前。每次攻击都要付费，技力不足时会报错。"
}
var relics=Catalog.all_entries()
var actor:Dictionary={}
var occupied:Dictionary={}
var draft:=false

func snapshot(g):
	draft=g.pause=="cards"
	actor={}
	if draft:
		actor=g.armory.actor.duplicate(true)
	elif g.pause not in ["intro","prep"]:
		actor=g.battle.state()
	occupied={} if actor.is_empty() else Pool.used(actor.kits)

func tile(i:int,is_card:bool) -> Rect2:
	var step=150 if is_card else 120
	return Rect2(84+137*(i%COLUMNS),119+step*floori(float(i)/COLUMNS),129,step-7)

func draw(ui,entries:Array,cursor:int,is_card:bool):
	for i in entries.size():
		var key=entries[i]
		var box=tile(i,is_card)
		var selected=i==cursor
		var item=Program.CARDS[key] if is_card else relics[key]
		var live=is_card or Market.RELICS.has(key)
		var tint=Armory.COLORS[item.type] if is_card else VIOLET
		var center=box.get_center()
		var mark=""
		if not live:mark="预览"
		elif not actor.is_empty():
			if not is_card and actor.relics.has(key):mark="持有"
			if is_card and not actor.training and actor.inventory.has(key):mark="×%d"%actor.inventory[key]
		ui.draw_rect(box,TILE.lerp(tint,0.16) if selected else TILE)
		ui.draw_rect(box,tint if selected else LINE,false,3 if selected else 1)
		ui.label(item.type if is_card else key,box.position.x+9,box.position.y+21,14,tint,true)
		ui.label(mark,box.end.x-37,box.position.y+21,14,ui.AQUA if live else ui.DIM,true)
		if is_card:
			Armory.draw_icon(ui,key,center-Vector2(0,5),92)
		else:
			IconFrames.draw(ui,IconFrames.MEDAL,item.icon,center-Vector2(0,7),64)
		ui.mid(item.get("short",item.name),center.x,box.end.y-11,16 if item.name.length()>6 else 18,
			tint if selected else (ui.INK if live else ui.DIM),true)
	ui.rect(785,119,571,594,PANEL)
	if is_card:card_detail(ui,entries[cursor])
	else:relic_detail(ui,entries[cursor])

func heading(ui,title:String,category:String,subtitle:String,tint:Color):
	ui.rect(785,119,571,4,tint)
	ui.label(category,817,179,20,tint,true)
	ui.label(title,815,240,32 if title.length()>8 else 38,ui.INK,true)
	ui.label(subtitle,817,291,19,ui.GOLD,true)
	ui.rect(817,328,506,1,LINE)

func paragraph(ui,caption:String,body:String,y:int,tint:Color):
	ui.label(caption,817,y,18,tint,true)
	ui.draw_multiline_string(ui.font,Vector2(817,y+37),body,HORIZONTAL_ALIGNMENT_LEFT,506,21,4,ui.INK)

func relic_detail(ui,key:String):
	var live=Market.RELICS.has(key)
	var item=relics[key]
	var status="设计预览    /    尚未开放"
	if live:
		status="柜台出售    /    %d 金币"%Market.RELIC_PRICE
		if not actor.is_empty():status+="    /    "+("已持有" if actor.relics.has(key) else "未持有")
	heading(ui,item.name,key+"     /     "+Catalog.GROUPS[key.left(1)],status,VIOLET)
	IconFrames.draw(ui,IconFrames.MEDAL,item.icon,Vector2(1241,225),160)
	paragraph(ui,"藏品效果" if live else "预计效果",item.tip,374,VIOLET)
	ui.rect(817,508,506,1,LINE)
	paragraph(ui,"使用提示" if live else "用法预览",Catalog.HINTS.get(key,"购买后在本次夜班持续生效。"),552,ui.AQUA)
	if live:
		ui.label("获取途径    /    站厅柜台购买，本局持续生效",817,680,18,ui.DIM)
	else:
		ui.label("本版无法获得，开放时效果可能调整。",817,680,18,ui.DIM)

func card_detail(ui,key:String):
	var card=Program.CARDS[key]
	var tint=Armory.COLORS[card.type]
	var basic=key in Pool.BASIC
	var price=Market.BASIC_PRICE if basic else Market.ADVANCED_PRICE
	var weapon={"gun":"力场枪、道岔枪","hammer":"维修锤","":"全部武器"}[card.get("for","")]
	var subtitle=weapon
	if card.type==Program.VERB:subtitle+="    /    %d 技力"%card.cost
	heading(ui,card.name,card.type+"     /     "+("基础卡" if basic else "进阶卡"),subtitle,tint)
	Armory.draw_icon(ui,key,Vector2(1241,225),168)
	paragraph(ui,"触发条件" if card.type==Program.TEST else "卡牌效果",card.tip,370,tint)
	var hint=TIPS[card.type]
	if key=="while":hint="后面紧接一张条件牌，子槽装入攻击。试试「有余量」配「普通子弹」，换成免费弹会触发死循环报错。"
	paragraph(ui,"装配方法",hint,474,ui.AQUA)
	ui.rect(817,596,506,1,LINE)
	var source="清区、开箱或在柜台购买（%d 金币）"%price
	if Pool.START.has(key):source="起手 ×%d    /    "%Pool.START[key]+source
	ui.label(source,817,635,18,ui.DIM)
	var status="战斗试玩可使用全部卡牌"
	if not actor.is_empty():
		var held=Pool.holders(actor.kits,key)
		status="全卡试玩" if actor.training else "持有 %d   空闲 %d"%[actor.inventory.get(key,0),actor.inventory.get(key,0)-occupied.get(key,0)]
		status+="    /    "+("草稿" if draft else "已装")+"    "+held if held!="" else "    /    未装配"
	ui.label(status,817,678,17,ui.GOLD,true)
