extends RefCounted
## Paused workbench. The draft belongs to the menu until the player commits.
const Program = preload("res://combat/weapon_program.gd")
const Rules = preload("res://combat/session.gd")
const Pool = preload("res://combat/card_pool.gd")
const Market = preload("res://market.gd")
const IconFrames = preload("res://ui/icon_frames.gd")
const ATLAS = preload("res://ui/cards/atlas.png")
const SIZE = Vector2(1440,810)
const DARK = Color("09131c")
const PANEL = Color("101f2b")
const TILE = Color("1a303e")
const EDGE = Color("395363")
const COLORS = {"谓词":Color("81deff"),"定语":Color("81e0bd"),"条件":Color("ffbf64"),"循环":Color("d2b0ff")}
const SAMPLE = Rect2(620,103,276,52)
const CHARM = Rect2(56,646,840,54)
const LIBRARY = Rect2(918,103,466,597)
const CLEAR = Rect2(1246,115,118,36)
const ROWS = {"谓词":133,"定语":245,"条件":357,"循环":469}
const ICON_ORDER = ["swing","smash","chime","guide","round","info","true","splash","fan","boost",
	"long","ready","full","low","follow","faulted","wounded","twice","thrice","while"]
const SAVE = Rect2(1110,729,274,60)
const BACK = Rect2(1216,29,168,50)
const AMPLIFY = Rect2(524,176,238,36)
const LIFE = Rect2(720,29,204,50)
const POINTS = Rect2(938,29,204,50)
var actor:Dictionary
var trial:Dictionary
var index:int
var slot:int
var child:bool
var cursor:String
var pointer:Vector2
var preview:Dictionary
var enhanced:=false
var hammer_damage:int
var options:Dictionary
var drag:Dictionary
var feedback:String
var occupied:Dictionary
var ui

func frame() -> String:
	return Program.WEAPONS[index]

func kit() -> Dictionary:
	return actor.kits[frame()]

func open(g):
	if g.winding:
		g.notify("挥锤结束后可装卡",1.0)
		return
	g.pause="cards"
	g.sync_mouse()
	actor=g.battle.state()
	hammer_damage=g.loadout.damage()
	trial=actor.duplicate()
	pointer=Vector2(-1,-1)
	drag={}
	feedback=""
	select_frame(0 if actor.weapon=="hammer" else Program.WEAPONS.find(actor.gun_frame))

func close(g, save:bool):
	if save and not g.battle.equip(index,actor.kits,actor.charm): return
	if save: g.notify("已装备  /  "+Program.FRAMES[frame()].name,1.5)
	g.release_attack=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_SPACE)
	g.pause=""
	g.sync_mouse()
	actor={}
	trial={}
	drag={}

func select_frame(i:int):
	index=i
	enhanced=false
	options={}
	var counts={"谓词":0,"定语":0,"条件":0,"循环":0}
	for key in Program.CARDS:
		if not Program.allowed(frame(),1,false,key): continue
		var kind=Program.CARDS[key].type
		var n:int=counts[kind]
		options[key]=Rect2(939+72*n,ROWS[kind]+19,64,72)
		counts[kind]+=1
	select_slot(0,false)
	refresh()

func refresh():
	occupied=Pool.used(actor.kits)
	preview=Program.new().run(frame(),kit(),trial,actor.charm)

func available(key:String) -> int:
	return actor.inventory.get(key,0)-occupied.get(key,0)

func missing(key:String) -> String:
	if not actor.inventory.has(key): return "尚未获得，可通过清区、开箱或购买获得"
	return "已装在"+Pool.holders(actor.kits,key)+"，请先卸下"

func can_apply(next:Dictionary) -> bool:
	if not Program.valid(frame(),next): return false
	var all_kits=actor.kits.duplicate()
	all_kits[frame()]=next
	return Pool.shortage(actor,all_kits)==""

func cycle_life():
	trial.hp=trial.hp-10 if trial.hp>10 else actor.max_hp
	refresh()

func cycle_points():
	trial.points=trial.points-1 if trial.points>0 else actor.capacity
	refresh()

func selected() -> String:
	return card_at([slot,child])

func card_at(place:Array) -> String:
	return kit().sockets.get(place[0],"") if place[1] else kit().slots[place[0]]

func select_slot(i:int, nested:bool):
	slot=i
	child=nested
	cursor=selected()

func put(key:String):
	if key==selected(): return
	if not Program.allowed(frame(),slot,child,key):
		feedback="支路仅接收谓词" if child else "分叉只接收条件"
		return
	var next=kit().duplicate(true)
	write_card(next,[slot,child],key)
	if not can_apply(next):
		feedback=missing(key)
		return
	actor.kits[frame()]=next
	select_slot(slot,child)
	refresh()

func write_card(data:Dictionary, place:Array, key:String, attached:=""):
	var i:int=place[0]
	if not place[1]: data.slots[i]=key
	var subcard=key if place[1] else attached
	if subcard=="": data.sockets.erase(i)
	else: data.sockets[i]=subcard

func attachment(place:Array) -> String:
	if place.is_empty() or place[1]: return ""
	return kit().sockets.get(place[0],"")

# Compute a complete proposal before changing the draft. Swaps must be
# legal in both directions. A parent card carries its child as one unit.
func proposal(to:Array) -> Dictionary:
	var source:Array=drag.source
	if to.is_empty() or to==source: return {}
	if not source.is_empty() and source[0]==to[0]: return {}
	if source.is_empty() and card_at(to)==drag.key: return kit()
	var next=kit().duplicate(true)
	if not source.is_empty(): write_card(next,source,card_at(to),attachment(to))
	write_card(next,to,drag.key,attachment(source))
	return next if can_apply(next) else {}

func example_index() -> int:
	for i in Program.EXAMPLES[frame()].size():
		if Program.example(frame(),i)==kit(): return i
	return -1

func cycle_sample():
	if not actor.training:
		feedback="战斗试玩可使用全部示例"
		return
	var i=(example_index()+1)%Program.EXAMPLES[frame()].size()
	actor.kits[frame()]=Program.example(frame(),i)
	select_slot(0,false)
	refresh()

func cycle_charm():
	actor.charm=(actor.charm+1)%Program.CHARMS.size()
	refresh()

func tab_rect(i:int) -> Rect2:
	return Rect2(56+187*i,103,177,52)

func slot_rect(i:int, nested:=false) -> Rect2:
	var center:Vector2
	var size=Vector2(108,134)
	match frame():
		"switch":
			center=[Vector2(146,347),Vector2(358,265),Vector2(573,265),
				Vector2(358,427),Vector2(573,427),Vector2(796,347)][i]
			size=Vector2(96,118)
		"hammer": center=Vector2(207+i*269,340)
		_: center=Vector2(154+i*161,340)
	if nested:
		if frame()=="switch": return Rect2(center+Vector2(43,18),Vector2(58,68))
		return Rect2(center+Vector2(-33,78),Vector2(66,76))
	return Rect2(center-size/2,size)

func positions() -> Array:
	var out=[]
	for i in kit().slots.size():
		out.append([i,false])
		if Program.has_socket(frame(),i,kit().slots[i]): out.append([i,true])
	return out

func hovered_slot() -> Array:
	var places=positions()
	places.reverse()
	for pair in places:
		if slot_rect(pair[0],pair[1]).has_point(pointer): return pair
	return []

func hovered_card() -> String:
	for key in options:
		if options[key].has_point(pointer): return key
	return ""

func inspected_card() -> String:
	var place=hovered_slot()
	if not place.is_empty():return card_at(place)
	var key=hovered_card()
	return cursor if key=="" else key

func relic_rect(i:int) -> Rect2:
	return Rect2(272+i*41,34,38,38)

func inspected_relic() -> String:
	for i in actor.relics.size():
		if relic_rect(i).has_point(pointer):return actor.relics.keys()[i]
	return ""

func dragging() -> bool:
	return not drag.is_empty() and drag.moving

func release():
	if drag.is_empty(): return
	var to=hovered_slot()
	if not drag.moving:
		if drag.source.is_empty() and hovered_card()==drag.key: put(drag.key)
	elif not to.is_empty() and to!=drag.source:
		var next=proposal(to)
		if next.is_empty(): feedback="槽位不匹配，保留原卡"
		else:
			actor.kits[frame()]=next
			select_slot(to[0],to[1])
			refresh()
	elif not drag.source.is_empty() and LIBRARY.has_point(pointer):
		put("")
	drag={}

func charm_rect() -> Rect2:
	return CHARM

func toggle_amplifier():
	enhanced=not enhanced
	refresh()

func mouse(g,e):
	pointer=e.position*SIZE/g.hud.size.max(Vector2.ONE)
	if e is InputEventMouseMotion: feedback=""
	if not drag.is_empty() and pointer.distance_to(drag.start)>6: drag.moving=true
	if not e is InputEventMouseButton: return
	if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
		if not drag.is_empty():
			drag={}
			return
		var place=hovered_slot()
		if not place.is_empty():
			select_slot(place[0],place[1])
			put("")
		return
	if e.button_index!=MOUSE_BUTTON_LEFT: return
	if not e.pressed:
		release()
		return
	feedback=""
	drag={}
	if BACK.has_point(pointer): close(g,false)
	elif SAVE.has_point(pointer): close(g,true)
	elif frame()=="hammer" and AMPLIFY.has_point(pointer): toggle_amplifier()
	elif LIFE.has_point(pointer): cycle_life()
	elif POINTS.has_point(pointer): cycle_points()
	elif SAMPLE.has_point(pointer): cycle_sample()
	elif charm_rect().has_point(pointer): cycle_charm()
	elif CLEAR.has_point(pointer): put("")
	else:
		for i in Program.WEAPONS.size():
			if tab_rect(i).has_point(pointer):
				select_frame(i)
				return
		var place=hovered_slot()
		if not place.is_empty(): select_slot(place[0],place[1])
		var key=hovered_card() if place.is_empty() else selected()
		if place.is_empty() and key!="" and not actor.training and available(key)<=0:
			feedback=missing(key)
			return
		if key!="": drag={"key":key,"source":place,"start":pointer,"moving":false}

func handle(g,e):
	if e is InputEventMouse:
		mouse(g,e)
		return
	if not (e is InputEventKey and e.pressed and not e.echo): return
	feedback=""
	if not drag.is_empty():
		if e.keycode==KEY_ESCAPE: drag={}
		return
	pointer=Vector2(-1,-1)
	var k=e.keycode
	match k:
		KEY_1,KEY_2,KEY_3: select_frame(k-KEY_1)
		KEY_ESCAPE,KEY_K: close(g,false)
		KEY_ENTER,KEY_KP_ENTER: close(g,true)
		KEY_P: cycle_sample()
		KEY_V: cycle_charm()
		KEY_X:
			if frame()=="hammer":toggle_amplifier()
		KEY_H: cycle_life()
		KEY_J: cycle_points()
		KEY_DELETE,KEY_BACKSPACE: put("")
		KEY_LEFT,KEY_RIGHT,KEY_TAB:
			var places=positions()
			var next=posmod(places.find([slot,child])+(-1 if k==KEY_LEFT else 1),places.size())
			select_slot(places[next][0],places[next][1])
		KEY_UP,KEY_DOWN:
			var keys=options.keys().filter(func(key):return Program.allowed(frame(),slot,child,key))
			var current=keys.find(cursor)
			if current<0: current=0 if k==KEY_UP else -1
			cursor=keys[posmod(current+(1 if k==KEY_DOWN else -1),keys.size())]
		KEY_SPACE:
			if cursor!="": put(cursor)

func button(r:Rect2, text:String, tint:Color, active:=false, size:=18):
	var over=r.has_point(pointer)
	ui.draw_rect(r,tint if active else (EDGE if over else TILE))
	if over: ui.draw_rect(r,ui.INK,false,2)
	ui.mid(text,r.get_center().x,r.get_center().y+size*0.35,size,DARK if active else tint,true)

func draw(view):
	ui=view
	ui.rect(0,0,1440,810,Color("06101adb"))
	ui.rect(56,0,155,5,ui.GOLD)
	ui.rect(211,0,46,5,ui.AQUA)
	ui.label("武器装配",52,69,40,ui.INK,true)
	for x in [239,249]: ui.rect(x,43,5,23,ui.GOLD)
	var simulated=actor.hp!=trial.hp or actor.points!=trial.points
	ui.label("仅模拟" if simulated else "预演",622,62,18,ui.GOLD if simulated else ui.DIM)
	button(LIFE,"H   生命   %d / %d"%[trial.hp,trial.max_hp],ui.GOLD if actor.hp!=trial.hp else ui.INK)
	button(POINTS,"J   技力   %d / %d"%[trial.points,trial.capacity],ui.GOLD if actor.points!=trial.points else ui.ICE)
	button(BACK,"Esc   取消",ui.DIM)
	draw_weapons()
	draw_board()
	draw_preview()
	draw_palette()
	ui.draw_rect(charm_rect(),EDGE if charm_rect().has_point(pointer) else PANEL)
	ui.label("V   饰品",76,680,17,ui.DIM,true)
	ui.label(Program.CHARMS[actor.charm],183,681,20,ui.GOLD,true)
	ui.label(Program.CHARM_TIPS[actor.charm],341,680,17,ui.INK)
	ui.label("›",860,681,25,ui.GOLD,true)
	ui.rect(56,716,1328,1,EDGE)
	if dragging():
		ui.label("松开放置       拖回卡库卸下       Esc  取消拖拽",56,766,19,ui.AQUA,true)
	elif pointer.x>=0:
		ui.label("拖到槽位装入       拖动换位       右键卸下",56,766,19,ui.INK)
	else:
		ui.label("拖拽装入     /     ← →  选槽      ↑ ↓  选卡      空格  装入      Del  卸下",56,766,18,ui.DIM)
	if drag.is_empty():ui.label("N   夜班图鉴",937,766,18,ui.AQUA,true)
	button(SAVE,"Enter    保存并装备",ui.GOLD,true,22)
	for i in actor.relics.size():
		var relic=Market.RELICS[actor.relics.keys()[i]]
		var tile=relic_rect(i)
		ui.draw_rect(tile,PANEL)
		IconFrames.draw(ui,IconFrames.MEDAL,relic.icon,tile.get_center(),tile.size.x)
		if tile.has_point(pointer) and not dragging():
			ui.draw_rect(tile,ui.GOLD,false,2)
			ui.rect(264,82,976,60,DARK)
			ui.label(relic.name+"    "+relic.tip,283,120,17,ui.GOLD,true)
	draw_drag()
	ui=null

func draw_weapons():
	for i in Program.WEAPONS.size():
		var tab=tab_rect(i)
		var tint=ui.GOLD if i==index else ui.INK
		button(tab,"       "+Program.FRAMES[Program.WEAPONS[i]].name,tint,i==index,20)
		var ink=DARK if i==index else tint
		var texture=ui.WEAPON_ICONS[Program.WEAPONS[i]].icon
		ui.draw_texture_rect(texture,Rect2(tab.position+Vector2(34,7),Vector2(38,38)),false,ink)
		ui.label(str(i+1),tab.position.x+11,136,16,ink,true)
	if actor.training:
		var sample=example_index()
		button(SAMPLE,"P   示例   /   "+("自定义" if sample<0 else Program.EXAMPLES[frame()][sample][0]),ui.AQUA)
	else:
		var total=0
		var free=0
		for key in actor.inventory:
			total+=actor.inventory[key]
			free+=available(key)
		ui.draw_rect(SAMPLE,PANEL)
		ui.mid("空闲  %d    /    持有  %d"%[free,total],SAMPLE.get_center().x,136,19,ui.AQUA,true)

func draw_drag():
	if dragging():
		var pos=(pointer+Vector2(14,-76)).clamp(Vector2(4,4),SIZE-Vector2(80,98))
		ui.draw_rect(Rect2(pos+Vector2(5,6),Vector2(76,94)),Color("02070ca8"))
		card_face(Rect2(pos,Vector2(76,94)),drag.key,ui.INK)

static func card_region(key:String) -> Rect2:
	var cell=ICON_ORDER.find(key)
	return Rect2((cell%5)*64,floori(cell/5.0)*64,64,64)

# Standalone cards in the shop, loot choices and pickup notice.
static func draw_icon(view,key:String,center:Vector2,side:float):
	IconFrames.draw(view,IconFrames.CARD,ATLAS,center,side,card_region(key))

# Existing card faces and the damage preview use just the artwork.
func icon(key:String,center:Vector2,side:float):
	var size=Vector2.ONE*side
	ui.draw_texture_rect_region(ATLAS,Rect2((center-size/2).round(),size),card_region(key))

func chamfer(r:Rect2,cut:int,color:Color):
	var a=r.position
	var b=r.end
	ui.draw_colored_polygon(PackedVector2Array([a,Vector2(b.x-cut,a.y),Vector2(b.x,a.y+cut),
		b,Vector2(a.x+cut,b.y),Vector2(a.x,b.y-cut)]),color)

func card_face(r:Rect2,key:String,border:Color):
	var card=Program.CARDS[key]
	var tint=COLORS[card.type]
	var large=r.size.x>=90
	var center=r.get_center()
	var cut=10 if large else 7
	chamfer(r,cut,border)
	chamfer(r.grow(-2),cut-1,DARK.lerp(tint,0.10 if large else 0.08))
	ui.rect(r.position.x+4,r.position.y+2,r.size.x*0.33,3,tint)
	var scale=minf(r.size.x-4,r.size.y-16)
	icon(key,center+Vector2(0,2),scale)
	if card.get("cost",0)>0 or key=="boost":
		var pt=Vector2(r.end.x-10,r.position.y+10)
		var cost="+1" if key=="boost" else str(card.cost)
		ui.draw_circle(pt,12,DARK)
		ui.draw_circle(pt,10,ui.ICE)
		ui.mid(cost,pt.x,pt.y+5,13 if key=="boost" else 15,DARK,true)
	if card.type==Program.TEST:
		ui.draw_rect(Rect2(r.end-Vector2(15,15),Vector2(10,10)),tint,false,2)

# A repeated condition can open multiple paths at the same socket.
func last_route(records:Array,i:int) -> Dictionary:
	for n in range(records.size()-1,-1,-1):
		if records[n].slot==i:return records[n]
	return {}

func draw_branch_points(i:int):
	var path=last_route(preview.side_paths,i)
	var tile=slot_rect(i,true)
	var x=tile.get_center().x
	var y=tile.end.y+21
	if frame()=="switch":
		x=slot_rect(i).get_center().x-10
		y=slot_rect(i).end.y+20
	if not path.is_empty():
		var label="独立 %d→%d"%[preview.start_points,path.points]
		if frame()!="switch":label+="  主路余%d"%path.main
		ui.mid(label,x,y,15,ui.ICE,true)
		return
	var merge=last_route(preview.merges,i)
	if merge.is_empty():ui.mid("未触发",x,y,15,ui.DIM)
	else:ui.mid("汇合取 %d"%merge.points,x,y,15,ui.GOLD,true)

func link_slots(a:int,b:int):
	var source=slot_rect(a)
	var dest=slot_rect(b)
	var start=Vector2(source.end.x,source.get_center().y)
	var end=Vector2(dest.position.x,dest.get_center().y)
	var x=(start.x+end.x)*0.5
	var color=ui.AQUA if b in preview.visited and a in preview.visited else EDGE
	if frame()=="switch" and b==5 and b in preview.visited and a-1 in preview.visited:
		color=ui.AQUA
	var points=PackedVector2Array([start,Vector2(x,start.y),Vector2(x,end.y),end])
	ui.draw_polyline(points,color,3)
	ui.draw_colored_polygon(PackedVector2Array([end,end+Vector2(-9,-6),end+Vector2(-9,6)]),color)
	if a==0 and frame()=="switch":
		var p=Vector2(x,end.y)
		var merge=last_route(preview.merges,0)
		var text="支路" if b==1 else "主路"
		if not merge.is_empty():text+=" %d→%d"%[preview.start_points,merge.branch if b==1 else merge.main]
		elif b not in preview.visited:
			text="未开启"
			color=ui.DIM
		ui.rect(p.x-44,p.y-15,88,30,DARK)
		ui.mid(text,p.x,p.y+6,16,color,true)

func draw_board():
	ui.rect(56,166,840,363,PANEL)
	for x in range(76,894,24):
		for y in range(186,529,24): ui.rect(x,y,2,2,Color("233645"))
	var layout=Program.FRAMES[frame()]
	if layout.has("gate"):
		for lane in layout.lanes:
			link_slots(layout.gate,lane.front())
			link_slots(lane.back(),layout.join.front())
	for lane in layout.lanes:
		for i in range(1,lane.size()): link_slots(lane[i-1],lane[i])
	ui.label("间隔   %.2f s"%(layout.delay+preview.extra_delay),75,196,17,ui.AQUA,true)
	if layout.has("amplifier"): draw_amplifier(layout.amplifier)
	if actor.faulted.get(frame(),false): ui.label("上次报错",784,196,17,ui.RED,true)
	if layout.has("gate"):
		var merge=last_route(preview.merges,0)
		ui.mid("起手 %d"%preview.start_points,146,262,17,ui.ICE,true)
		var join="汇合"
		if not merge.is_empty():join="汇合取 %d"%merge.points
		elif preview.has("join_points"):join="可用 %d"%preview.join_points
		ui.mid(join,796,262,17,ui.GOLD if preview.has("join_points") else ui.DIM,true)
		ui.label("上下路汇合取最低余额，条件子槽独立结束",305,192,16,ui.DIM)
	elif frame()!="hammer" and not kit().sockets.is_empty():
		ui.label("子槽从起手技力扣费，主路保留原余额",305,192,16,ui.DIM)
	for pair in positions():
		draw_slot(pair)
		if pair[1]:draw_branch_points(pair[0])

func draw_amplifier(i:int):
	var r=slot_rect(i)
	var key=kit().slots[i]
	var bonus=Program.amplify_bonus(key)
	var active=preview.effects.any(func(effect):return effect.amp>0)
	var tint=ui.GOLD if active else ui.DIM
	ui.label("强击电芯   × %d"%actor.cells,246,198,18,ui.GOLD if actor.cells>0 else ui.DIM,true)
	button(AMPLIFY,"X    强化预演  /  "+("开" if enhanced else "关"),ui.GOLD,enhanced,17)
	# A rail and label stay visible even when the first card is dragged out.
	var cx=r.get_center().x
	ui.rect(cx-70,221,140,30,tint)
	ui.mid("增幅槽"+("   +%d"%bonus if bonus>0 else ""),cx,242,17,DARK,true)
	ui.draw_rect(r.grow(6),tint,false,2)
	var note="按 X 强化，首槽产生的首段命中时消耗 1 枚电芯"
	if key=="":note="将卡牌拖入增幅槽，普通挥锤不消耗电芯"
	elif not active:note="首槽本次未产生攻击，后续槽位不继承增幅"
	elif enhanced:
		note="首段基础伤害 +%d   /   "%bonus+("命中后电芯 −1" if actor.cells>0 else "无电芯，仅供模拟")
	elif preview.effects.any(func(effect):return effect.key=="chime"):
		note="普通挥锤时谐振命中回复 1 枚电芯，每锤限一次"
	ui.label(note,308,243,17,ui.GOLD if enhanced else ui.DIM)

func draw_slot(place:Array):
	var i:int=place[0]
	var nested:bool=place[1]
	var r=slot_rect(i,nested)
	var key=card_at(place)
	var active=i==slot and nested==child
	var hovering=r.has_point(pointer)
	var border=EDGE if key=="" else Color(COLORS[Program.CARDS[key].type],0.72)
	if active: border=ui.GOLD
	elif hovering: border=ui.INK
	var failed=preview.errors.any(func(err):return err.slot==i and err.child==nested)
	if failed: border=ui.RED
	if dragging():
		var legal=not proposal(place).is_empty()
		border=ui.AQUA if legal else (ui.RED if hovering else EDGE)
		if legal and hovering:
			chamfer(r.grow(7),11,Color(ui.AQUA,0.32))
			border=ui.INK
	if nested:
		if i not in preview.branches and not active and not dragging() and not hovering: border=EDGE
		if frame()!="switch": ui.rect(r.get_center().x-1,r.position.y-11,2,11,ui.AQUA if i in preview.branches else EDGE)
		ui.mid("+",r.position.x-12,r.get_center().y+6,19,ui.AQUA if i in preview.branches else ui.DIM,true)
	if key!="":
		card_face(r,key,border)
	else:
		chamfer(r,10,border)
		chamfer(r.grow(-2),9,DARK)
		var c=r.get_center()
		for v in [Vector2(11,0),Vector2(0,11)]: ui.draw_line(c-v,c+v,border,3)
	if nested:
		if active: ui.draw_rect(r.grow(3),ui.GOLD,false,2)
		return
	ui.label("%02d"%(i+1),r.position.x+8,r.position.y+20,14,ui.INK if i in preview.visited else ui.DIM,true)
	if failed:
		ui.draw_circle(r.end-Vector2(6,6),12,ui.RED)
		ui.mid("!",r.end.x-6,r.end.y,18,DARK,true)
	if active and not dragging():
		var p=Vector2(r.get_center().x,r.position.y-5)
		ui.draw_colored_polygon(PackedVector2Array([p,p-Vector2(8,10),p+Vector2(8,-10)]),ui.GOLD)

# All segments connected with a single target. Exclude splash and side pellets.
func direct_damage(kind:int) -> int:
	var total:=0
	for i in preview.effects.size():
		var effect=preview.effects[i]
		var power:int=effect.power
		if frame()=="hammer": power=Rules.hammer_power(power,hammer_damage,effect.amp if enhanced else 0)
		else: power=Rules.projectile_power(power,effect.key,kind,effect.fan)
		total+=Rules.after_resist(power,Rules.RESISTS[kind].get(effect.school,0))
	return total

func draw_preview():
	ui.rect(56,540,840,95,PANEL)
	ui.label("技力  %d → %d"%[trial.points,preview.points],76,576,18,ui.ICE,true)
	ui.label("直击    赶车影 %d     聚灯兽 %d     引弧核 %d"%[direct_damage(0),direct_damage(1),direct_damage(2)],76,613,16,ui.DIM)
	var x=242
	for effect in preview.effects:
		icon(effect.key,Vector2(x,569),40)
		x+=48
	if preview.effects.is_empty(): ui.label("未触发",236,576,17,ui.DIM,true)
	elif enhanced and preview.effects[0].amp>0: ui.rect(222,593,40,3,ui.GOLD)
	if not preview.errors.is_empty():
		var err=preview.errors.back()
		var suffix="   退 1 点" if preview.refund else ""
		ui.label(err.text+suffix,537,614,17,ui.RED,true)
	elif preview.effects.size()>0:
		ui.label("%d 段"%preview.effects.size(),818,577,17,ui.AQUA,true)

func draw_palette():
	ui.draw_rect(LIBRARY,PANEL)
	var remove=dragging() and not drag.source.is_empty()
	if remove:
		ui.draw_rect(LIBRARY,ui.GOLD if LIBRARY.has_point(pointer) else EDGE,false,3)
		ui.label("拖回卸下",1248,142,18,ui.GOLD,true)
	else: button(CLEAR,"Del   卸下",ui.DIM,false,16)
	var detail=inspected_card()
	var place=hovered_slot()
	for kind in ROWS:
		var y=ROWS[kind]
		ui.label(kind,940,y+3,17,COLORS[kind],true)
		ui.rect(988,y-4,228 if kind=="谓词" else 374,1,EDGE)
	for key in options:
		var r:Rect2=options[key]
		var tint=COLORS[Program.CARDS[key].type]
		var over=r.has_point(pointer)
		var focused=key==cursor and pointer.x<0
		var border=ui.INK if over or focused else Color(tint,0.44)
		if over or focused: chamfer(r.grow(3),8,Color(tint,0.36))
		card_face(r,key,border)
		if not actor.training:
			var free=available(key)
			if free==0: chamfer(r,7,Color("06101abd") if not actor.inventory.has(key) else Color("06101a85"))
			ui.rect(r.position.x,r.end.y-17,23,17,DARK)
			ui.mid(str(free),r.position.x+11,r.end.y-3,14,ui.AQUA if free else ui.DIM,true)
	ui.rect(939,583,424,1,EDGE)
	if dragging(): detail=drag.key
	if detail=="":
		var hint="拖入一张卡牌"
		if not place.is_empty() and place[1]: hint="子槽只接收谓词"
		elif frame()=="switch" and slot==0: hint="下路常通，条件成立时加开上路"
		ui.label(hint,941,631,20,ui.INK,true)
	else:
		var card=Program.CARDS[detail]
		ui.label(card.name,941,626,21,COLORS[card.type],true)
		if card.type==Program.VERB:ui.draw_sp_cost(card.cost,Rect2(1046,597,70,42))
		if not actor.training:
			ui.label("空闲 %d / 共 %d"%[available(detail),actor.inventory.get(detail,0)],1220,623,16,ui.AQUA)
		ui.label(card.tip,941,655,17,ui.INK)
		if feedback=="":
			var info="子槽独立扣费，所在路线余额不变" if card.type==Program.TEST else ""
			var focus=slot if place.is_empty() else place[0]
			if frame()=="switch" and focus==0 and card.type==Program.TEST:info="首槽控制上路，上下路汇合时取最低余额"
			if not actor.training:
				if not actor.inventory.has(detail): info="清区、开箱或购买可获得"
				elif occupied.get(detail,0)>0:
					info=("成立时追加，主路常通   /   " if card.type==Program.TEST else "已装在  ")+Pool.holders(actor.kits,detail)
			if frame()=="hammer" and (actor.training or actor.inventory.has(detail)):
				info="增幅槽   /   本牌产生的首段基础伤害 +%d"%Program.amplify_bonus(detail)
			ui.label(info,941,683,15,ui.DIM)
	if feedback!="": ui.label(feedback,941,686,15,ui.RED,true)
