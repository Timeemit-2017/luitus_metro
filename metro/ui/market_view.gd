extends RefCounted
## The actual offer drives its art, tooltip, price and purchase state.
const Items=preload("res://items.gd")
const Market=preload("res://market.gd")
const Armory=preload("res://ui/armory.gd")
const IconFrames=preload("res://ui/icon_frames.gd")
const Program=preload("res://combat/weapon_program.gd")
const ATLAS=preload("res://ui/shop/atlas.png")
const EQUIPMENT={"boots":3,"hammer":4,"coat":5,"knees":6,"grip":7,"battery":8}
const COLORS={"补给":Color("87ddbe"),"装备":Color("ffd08d"),"卡牌":Color("7edaf8"),"藏品":Color("d6b0ff")}
const PANEL=Color("0b1621")
const TILE=Color("152633")
const LINE=Color("344b59")

func tile(i:int) -> Rect2:
	return Rect2(114+258*(i%3),203+211*floori(i/3.0),244,196)

func hit(point:Vector2,selected:int) -> int:
	if Rect2(933,549,368,42).has_point(point): return selected
	for i in 6:
		if tile(i).has_point(point): return i
	return -1

func box_rect(i:int) -> Rect2:
	return Rect2(151+i*384,234,370,359)

func item_icon(ui,item,center:Vector2,side:int):
	if item is Items.Supplies:
		if item.coins>0 and item.kits==0:
			ui.draw_circle(center,side*0.33,ui.GOLD)
			ui.draw_circle(center,side*0.26,Color("86521f"))
			ui.draw_circle(center,side*0.19,ui.GOLD)
			return
		var supply=2 if item.coins>0 else int(item.charges>0)
		IconFrames.draw(ui,IconFrames.SUPPLY,ATLAS,center,side,Rect2(supply*64,0,64,64),item.enhanced)
		return
	var index:int=EQUIPMENT[item.id]
	var region=Rect2((index%3)*64,floori(index/3.0)*64,64,64)
	ui.draw_texture_rect_region(ATLAS,Rect2(center-Vector2.ONE*side/2,Vector2.ONE*side),region)

func icon(ui,offer:Dictionary,center:Vector2,side:int):
	match offer.kind:
		"藏品": IconFrames.draw(ui,IconFrames.MEDAL,Market.RELICS[offer.relic].icon,center,side)
		"卡牌": Armory.draw_icon(ui,offer.card,center,side)
		_: item_icon(ui,offer.item,center,side)

func draw(ui):
	var g=ui.game
	ui.rect(82,67,1276,672,PANEL)
	ui.rect(82,67,159,5,ui.GOLD)
	ui.rect(241,67,42,5,ui.AQUA)
	ui.label(g.shop_name,113,140,38,ui.INK,true)
	ui.label(g.Rail.NAMES[g.stop]+"  /  非付费区",406,136,19,ui.DIM)
	ui.label("急救包  %d     电芯  %d"%[g.medkits,g.strikes],800,136,18,ui.AQUA,true)
	ui.draw_circle(Vector2(1163,127),10,ui.GOLD)
	ui.draw_circle(Vector2(1163,127),6,Color("a36529"))
	ui.label("金币  %d"%g.coins,1185,136,23,ui.GOLD,true)
	ui.rect(114,171,1212,1,LINE)
	for i in g.shop_stock.size():
		var r=tile(i)
		var offer=g.shop_stock[i]
		var selected=i==g.shop_choice
		var status=g.shop_unavailable(offer)
		var sold=status in ["已售罄","已装备","全卡试玩"]
		var tint=COLORS[offer.kind]
		var c=r.get_center()
		ui.draw_rect(r,TILE.lerp(tint,0.11) if selected else TILE)
		ui.draw_rect(r,tint if selected else LINE,false,3 if selected else 1)
		ui.rect(r.position.x,r.position.y,48,4,tint)
		ui.key(str(i+1),r.position.x+14,r.position.y+39,28)
		ui.label(offer.kind,r.end.x-54,r.position.y+32,16,tint,true)
		icon(ui,offer,c-Vector2(0,29),96)
		ui.mid(offer.title,c.x,c.y+40,21,ui.INK,true)
		if sold: ui.draw_rect(r,Color("060c147a"))
		ui.mid(status if sold else "%d 金币"%offer.price,c.x,c.y+78,18,ui.DIM if sold else ui.GOLD,true)
	detail(ui,g.shop_stock[g.shop_choice])
	ui.rect(114,641,1212,1,LINE)
	ui.label(g.shop_feedback if g.shop_feedback!="" else "悬停查看效果    /    点击或按 1–6 购买",115,694,19,ui.AQUA,true)
	ui.label("N  图鉴      方向键  选择      Enter  购买      Esc  离开",842,694,18,ui.DIM)

func detail(ui,offer:Dictionary):
	var g=ui.game
	var tint=COLORS[offer.kind]
	var status=g.shop_unavailable(offer)
	var p=g.battle.local_actor
	var tag=offer.kind
	var stock="可重复购买"
	match offer.kind:
		"卡牌":
			var card=Program.CARDS[offer.card]
			var weapon={"gun":"枪械","hammer":"维修锤","":"通用"}[card.get("for","")]
			tag+="  /  "+card.type+"  /  "+weapon
			if card.type==Program.VERB: tag+="   %d 技力"%card.cost
			stock="全卡试玩" if p.training else "持有 %d 张    本柜限购 1 张"%p.inventory.get(offer.card,0)
		"装备": stock="立即装备    本柜限购 1 件"
		"藏品": stock="已持有" if p.relics.has(offer.relic) else "当局持续生效    限购 1 件"
	ui.rect(908,203,418,407,TILE)
	ui.rect(908,203,418,4,tint)
	ui.label(tag,932,246,18,tint,true)
	icon(ui,offer,Vector2(1117,310),112)
	ui.mid(offer.title,1117,402,27,ui.INK,true)
	# Pixel font spacing varies between Latin, digits and Chinese.
	var line=""
	var y=443
	for ch in offer.desc:
		if ui.font.get_string_size(line+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x>362:
			ui.label(line,936,y,18,ui.INK)
			line=""
			y+=26
		line+=ch
	ui.label(line,936,y,18,ui.INK)
	ui.label(stock,936,531,16,ui.DIM)
	ui.rect(933,549,368,42,ui.GOLD if status=="" else LINE)
	ui.mid("购买    %d 金币"%offer.price if status=="" else status,1117,577,19,PANEL if status=="" else ui.INK,true)

func draw_box(ui):
	var g=ui.game
	var with_cards=not g.box_cards.is_empty()
	var mouse=ui.get_local_mouse_position()*Armory.SIZE/ui.size
	ui.mid("检修补给箱" if g.area==g.Rooms.SIDE else "站厅物资箱",720,137,39,ui.INK,true)
	ui.mid("任选一份，连同下方卡牌一起带走" if with_cards else "选择一份物资",720,186,20,ui.AQUA)
	for i in g.cards.size():
		var item=g.cards[i]
		var r=box_rect(i)
		var x=r.get_center().x
		ui.draw_rect(r,TILE if r.has_point(mouse) else PANEL)
		ui.draw_rect(r,ui.GOLD if r.has_point(mouse) else LINE,false,2)
		ui.rect(r.position.x,r.position.y,62,4,ui.GOLD)
		ui.key(str(i+1),r.position.x+21,282)
		item_icon(ui,item,Vector2(x,317),110)
		ui.mid(item.title,x,410,26,ui.INK,true)
		ui.mid(item.desc,x,450,17,ui.DIM)
		if with_cards:
			var key=g.box_cards[i]
			var card=Program.CARDS[key]
			ui.rect(x-159,474,318,1,LINE)
			Armory.draw_icon(ui,key,Vector2(x-103,530),72)
			ui.label(card.name,x-43,525,22,Armory.COLORS[card.type],true)
			ui.label("已有 %d 张"%g.battle.local_actor.inventory.get(key,0),x-43,558,16,ui.DIM)
			if r.has_point(mouse): ui.mid(card.tip,720,640,19,ui.ICE)
	var guide="悬停按 N 查看图鉴      " if with_cards else ""
	ui.mid(guide+"点击或按 1 / 2 / 3 领取      Esc 暂不拾取",720,695,19,ui.DIM)
