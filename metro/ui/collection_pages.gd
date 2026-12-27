extends RefCounted
## Browse the complete catalog separately from the player's available inventory.
const Catalog=preload("res://ui/relic_catalog.gd")
const Market=preload("res://market.gd")
const Armory=preload("res://ui/armory.gd")
const IconFrames=preload("res://ui/icon_frames.gd")
const Pool=preload("res://combat/card_pool.gd")
const Program=preload("res://combat/weapon_program.gd")
const Terms=preload("res://ui/guide_terms.gd")
const COLUMNS=4
const ROWS=4
const GRID=Rect2(84,119,664,594)
const CELL_SIZE=Vector2(160,144)
const CELL_STEP=Vector2(168,150)
const ICON_SIDE=92
const DETAIL=Rect2(785,119,571,594)
const ART_CENTER=Vector2(1241,218)
const ART_SIDE=164
const PANEL=Color("101e27")
const TILE=Color("132531")
const LINE=Color("344b59")
const VIOLET=Color("d6b0ff")
const TIPS={
	Program.VERB:"装入适配武器的主路或条件牌的子槽。道岔枪的上路也可装射击谓词。谓词从所在路线扣费，新支路从起手技力开始。",
	Program.MOD:"放在要修饰的谓词之前。若放在条件牌之前，只影响条件成立时执行的支路。",
	Program.TEST:"按本路余额判断技力条件。子槽从起手技力扣费，本路余额不变。道岔枪首槽只控制上路，上下路在第 6 槽前汇合。",
	Program.LOOP:"重复普通谓词时，在同一路逐次扣费。重复条件牌时，每次重新判断，成立就从起手技力新开支路，各支路独立结束。"
}
var links=preload("res://ui/term_links.gd").new()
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

func tile(i:int,scroll_row:int) -> Rect2:
	var cell=Vector2(i%COLUMNS,floori(float(i)/COLUMNS)-scroll_row)
	return Rect2(GRID.position+cell*CELL_STEP,CELL_SIZE)

# All three collections share the same hit box, inset outline, label and art area.
func frame(ui,box:Rect2,selected:bool,hovered:bool,tint:Color,tag:String,mark:String,title:String,live:=true):
	ui.draw_rect(box,tint if selected else (ui.DIM if hovered else LINE))
	ui.draw_rect(box.grow(-3 if selected else -1),TILE.lerp(tint,0.16) if selected else TILE)
	ui.label(tag,box.position.x+10,box.position.y+22,15,tint,true)
	var w=ui.bold.get_string_size(mark,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	ui.label(mark,box.end.x-w-10,box.position.y+22,15,ui.AQUA if live else ui.DIM,true)
	ui.mid(title,box.get_center().x,box.end.y-11,18,tint if selected else (ui.INK if live else ui.DIM),true)

func icon_center(box:Rect2) -> Vector2:
	return box.get_center()-Vector2(0,5)

func draw_item(ui,box:Rect2,selected:bool,hovered:bool,key:String,is_card:bool):
	var item=Program.CARDS[key] if is_card else relics[key]
	var live=is_card or Market.RELICS.has(key)
	var tint=Armory.COLORS[item.type] if is_card else VIOLET
	var mark=""
	if not live:mark="预览"
	elif not actor.is_empty():
		if not is_card and actor.relics.has(key):mark="持有"
		if is_card and not actor.training and actor.inventory.has(key):mark="×%d"%actor.inventory[key]
	frame(ui,box,selected,hovered,tint,item.type if is_card else key,mark,item.get("short",item.name),live)
	if is_card:Armory.draw_icon(ui,key,icon_center(box),ICON_SIDE)
	else:IconFrames.draw(ui,IconFrames.MEDAL,item.icon,icon_center(box),ICON_SIDE)

func heading(ui,title:String,category:String,subtitle:String,tint:Color):
	ui.draw_rect(DETAIL,PANEL)
	ui.rect(DETAIL.position.x,DETAIL.position.y,DETAIL.size.x,4,tint)
	links.write(ui,category,817,173,20,tint,true)
	ui.label(title,815,225,32,ui.INK,true)
	if subtitle!="":links.write(ui,subtitle,817,271,17,ui.GOLD,true)
	ui.rect(817,328,506,1,LINE)

func paragraph(ui,caption:String,body:String,y:int,tint:Color):
	ui.label(caption,817,y,18,tint,true)
	links.write(ui,body,817,y+37,20,ui.INK)

func relic_detail(ui,key:String):
	var live=Market.RELICS.has(key)
	var item=relics[key]
	var status="设计预览    /    尚未开放"
	if live:
		status="柜台出售    /    %d 金币"%Market.RELIC_PRICE
		if not actor.is_empty():status+="    /    "+("已持有" if actor.relics.has(key) else "未持有")
	heading(ui,item.name,key+"     /     "+Catalog.GROUPS[key.left(1)],status,VIOLET)
	IconFrames.draw(ui,IconFrames.MEDAL,item.icon,ART_CENTER,ART_SIDE)
	paragraph(ui,"藏品效果" if live else "预计效果",item.tip,374,VIOLET)
	ui.rect(817,508,506,1,LINE)
	paragraph(ui,"使用提示" if live else "用法预览",Catalog.HINTS.get(key,"购买后在本次夜班持续生效。"),552,ui.AQUA)
	if live:
		ui.label("购入后，本局持续生效。",817,680,18,ui.DIM)
	else:
		ui.label("本版无法获得，开放时效果可能调整。",817,680,18,ui.DIM)

# The whole tile is a document link, including the zero on a free predicate.
func symbol(ui,box:Rect2,key:String,tint:Color):
	links.targets.append({"key":key,"rect":box,"icon":true})
	var hovered=box.has_point(links.pointer)
	ui.draw_rect(box,Color(tint,0.17 if hovered else 0.08))
	ui.draw_rect(box,ui.GOLD if hovered else Color(tint,0.55),false,2 if hovered else 1)

func card_symbols(ui,key:String):
	var card=Program.CARDS[key]
	var x=817
	if card.type==Program.VERB:
		var cost=Rect2(x,241,76,44)
		symbol(ui,cost,"技力",ui.ICE)
		ui.draw_sp_cost(card.cost,cost)
		x+=96
	ui.label("适用武器",x,270,17,ui.DIM)
	x+=83
	for weapon in Program.WEAPONS:
		if not Program.allowed(weapon,1,false,key):continue
		var item=ui.WEAPON_ICONS[weapon]
		var box=Rect2(x,241,52,44)
		symbol(ui,box,Program.FRAMES[weapon].name,item.tint)
		ui.draw_texture_rect(item.icon,Rect2(x+6,243,40,40),false,item.tint)
		x+=62

func card_detail(ui,key:String):
	var card=Program.CARDS[key]
	var tint=Armory.COLORS[card.type]
	var basic=key in Pool.BASIC
	var price=Market.BASIC_PRICE if basic else Market.ADVANCED_PRICE
	heading(ui,card.name,card.type+"     /     "+("基础卡" if basic else "进阶卡"),"",tint)
	card_symbols(ui,key)
	Armory.draw_icon(ui,key,ART_CENTER,ART_SIDE)
	var bonus=Program.amplify_bonus(key)
	if bonus>0:links.write(ui,"增幅槽   /   首段基础伤害 +%d"%bonus,817,310,17,ui.DIM)
	var body=card.get("guide",card.tip)
	if not body.ends_with("。"):body+="。"
	paragraph(ui,"触发条件" if card.type==Program.TEST else "卡牌效果",body,370,tint)
	var hint=TIPS[card.type]
	if key=="while":hint="条件循环后紧接条件牌。先在本路判断，成立后用起手技力开启一条支路。各轮在同一支路扣费并重新判断，本路余额不变。"
	paragraph(ui,"装配方法",hint,474,ui.AQUA)
	ui.rect(817,596,506,1,LINE)
	var source="清区、开箱或在柜台购买（%d 金币）"%price
	if Pool.START.has(key):source="起手 ×%d    /    "%Pool.START[key]+source
	links.write(ui,source,817,635,18,ui.DIM)
	var status="战斗试玩可使用全部卡牌"
	if not actor.is_empty():
		var held=Pool.holders(actor.kits,key)
		status="全卡试玩" if actor.training else "持有 %d   空闲 %d"%[actor.inventory.get(key,0),actor.inventory.get(key,0)-occupied.get(key,0)]
		status+="    /    "+("草稿" if draft else "已装")+"    "+held if held!="" else "    /    未装配"
	ui.label(status,817,678,17,ui.GOLD,true)

func term_tile(ui,box:Rect2,selected:bool,hovered:bool,key:String,index:int):
	var item=Terms.BOOK[key]
	var x=box.position.x
	var y=box.position.y
	ui.draw_rect(box,ui.ICE if selected else (ui.DIM if hovered else LINE))
	ui.draw_rect(box.grow(-3 if selected else -1),Color("1d3c4c") if selected else TILE)
	ui.label("%02d"%(index+1),x+12,y+25,16,ui.ICE,true)
	ui.label(item.group,x+116,y+25,15,ui.DIM)
	ui.rect(x+12,y+36,136,1,LINE)
	ui.mid(key,x+80,y+77,22,ui.ICE if selected else ui.INK,true)
	ui.draw_multiline_string(ui.font,Vector2(x+10,y+106),item.brief,HORIZONTAL_ALIGNMENT_CENTER,140,14,2,ui.DIM)

func term_detail(ui,key:String,index:int):
	var item=Terms.BOOK[key]
	ui.draw_rect(DETAIL,PANEL)
	ui.rect(DETAIL.position.x,DETAIL.position.y,DETAIL.size.x,4,ui.ICE)
	ui.label("术语文档     /     "+item.group,817,173,19,ui.ICE,true)
	ui.label("%02d   /   %02d"%[index+1,Terms.BOOK.size()],1226,173,17,ui.DIM)
	ui.label(key,815,230,36,ui.INK,true)
	ui.label(item.brief,817,276,21,ui.GOLD,true)
	ui.rect(817,310,506,1,LINE)
	ui.label("规则",817,354,18,ui.ICE,true)
	ui.draw_multiline_string(ui.font,Vector2(817,393),item.rule,HORIZONTAL_ALIGNMENT_LEFT,506,20,-1,ui.INK)
	ui.rect(817,500,506,1,LINE)
	ui.label("实战举例",817,544,18,ui.AQUA,true)
	ui.draw_multiline_string(ui.font,Vector2(817,583),item.example,HORIZONTAL_ALIGNMENT_LEFT,506,20,-1,ui.INK)
