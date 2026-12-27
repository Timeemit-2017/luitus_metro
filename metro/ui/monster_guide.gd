extends RefCounted
## Paused field notes. Never spawns a live enemy or reveals untriggered reserves.
const Bestiary=preload("res://combat/bestiary.gd")
const Art=preload("res://art.gd")
const PANEL=Color("101e27")
const DIVIDER=Color("35434a")
const DARK=Color("081118")
const CATEGORY=[
	"感知中的残像，受击会中断动作，无法击退。",
	"周围的物件聚成实体。可击退，带甲时趁抬手破防。",
	"尚未聚成实体的场。引导弹共振，缓滞场可以消弹。"]
const Pages=preload("res://ui/collection_pages.gd")
const Program=preload("res://combat/weapon_program.gd")
const Market=preload("res://market.gd")
const TABS=["怪物","卡牌","藏品"]
enum { MONSTERS, CARDS, RELICS }
const BACK=Rect2(1168,45,188,49)
const TRIAL=Rect2(1100,722,256,44)
var pages=Pages.new()
var books=[Bestiary.BOOK.keys(),Program.CARDS.keys(),pages.relics.keys()]
var tab:=MONSTERS
var entries=books[tab]
var positions:=[0,0,0]
var cursor:=0
var present:Dictionary={}
var portrait:Texture2D
var from_title:=false
var return_to:=""

func select(index:int):
	cursor=posmod(index,entries.size())
	positions[tab]=cursor
	if tab!=MONSTERS:return
	var id=entries[cursor]
	var actor=Art.monster_scene(id,Bestiary.BOOK[id].kind).instantiate()
	portrait=actor.clips.idle
	actor.free()

func switch_tab(index:int,focus:=""):
	tab=posmod(index,books.size())
	entries=books[tab]
	select(entries.find(focus) if focus in entries else positions[tab])

func open(g):
	return_to=g.pause
	from_title=return_to=="intro"
	pages.snapshot(g)
	present.clear()
	var nearest=INF
	if not pages.actor.is_empty():
		for m in g.enemies:
			present[m.species]=present.get(m.species,0)+1
			var distance=m.body.position.distance_squared_to(g.player.position)
			if distance<nearest:
				nearest=distance
				positions[MONSTERS]=books[MONSTERS].find(m.species)
	var first=MONSTERS if from_title or not present.is_empty() else tab
	var focus=""
	if return_to=="cards":
		focus=g.armory.inspected_relic()
		first=RELICS if focus!="" else CARDS
		if first==CARDS:focus=g.armory.inspected_card()
	elif return_to=="gear" and not g.box_cards.is_empty():
		first=CARDS
		focus=g.box_cards[0]
		var mouse=g.hud.get_local_mouse_position()*Vector2(1440,810)/g.hud.size.max(Vector2.ONE)
		for i in g.box_cards.size():
			if g.hud.store.box_rect(i).has_point(mouse):focus=g.box_cards[i]
	elif return_to=="shop":
		var offer=g.shop_stock[g.shop_choice]
		if offer.has("relic"):
			first=RELICS
			focus=offer.relic
		elif offer.has("card"):
			first=CARDS
			focus=offer.card
	switch_tab(first,focus)
	g.pause="bestiary"
	g.sync_mouse()

func close(g):
	g.pause=return_to
	g.release_attack=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_SPACE)
	g.sync_mouse()

func try_monster(g):
	if not from_title or tab!=MONSTERS:return
	close(g)
	g.deploy(true,entries[cursor])

func tab_rect(i:int) -> Rect2:
	return Rect2(330+239*i,45,227,49)

func row(i:int) -> Rect2:
	if tab!=MONSTERS:return pages.tile(i,tab==CARDS)
	return Rect2(84,119+i*35,367,34)

func handle(g,e):
	if e is InputEventKey and e.pressed:
		var stride=1 if tab==MONSTERS else Pages.COLUMNS
		match e.keycode:
			KEY_UP:select(cursor-stride)
			KEY_DOWN:select(cursor+stride)
			KEY_LEFT:select(cursor-1)
			KEY_RIGHT:select(cursor+1)
		if e.echo:return
		match e.keycode:
			KEY_N,KEY_ESCAPE:close(g)
			KEY_ENTER,KEY_KP_ENTER:try_monster(g)
			KEY_1,KEY_2,KEY_3:switch_tab(e.keycode-KEY_1)
			KEY_TAB:switch_tab(tab+(-1 if e.shift_pressed else 1))
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:select(cursor-1)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:select(cursor+1)
		if e.button_index!=MOUSE_BUTTON_LEFT:return
		var pos=e.position*Vector2(1440,810)/g.hud.size.max(Vector2.ONE)
		if BACK.has_point(pos):
			close(g)
			return
		for i in TABS.size():
			if tab_rect(i).has_point(pos):
				switch_tab(i)
				return
		for i in entries.size():
			if row(i).has_point(pos):
				select(i)
				return
		if TRIAL.has_point(pos):try_monster(g)

func draw(ui):
	ui.rect(58,30,1324,750,DARK)
	ui.rect(58,30,1324,4,ui.GOLD)
	ui.label("夜班图鉴",85,83,34,ui.INK,true)
	var mouse=ui.get_local_mouse_position()*Vector2(1440,810)/ui.size.max(Vector2.ONE)
	for i in TABS.size():
		var box=tab_rect(i)
		var active=i==tab
		var ink=DARK if active else ui.INK
		var x=box.position.x
		ui.draw_rect(box,ui.GOLD if active else (DIVIDER if box.has_point(mouse) else PANEL))
		ui.label("[ %d ]"%(i+1),x+18,76,16,DARK if active else ui.DIM,true)
		ui.mid(TABS[i],x+113,78,22,ink,true)
		ui.label("%02d"%books[i].size(),x+178,77,18,ink)
	if BACK.has_point(mouse):ui.draw_rect(BACK,DIVIDER)
	ui.mid("N  /  Esc    返回",BACK.get_center().x,77,19,ui.INK,true)
	ui.rect(84,105,1272,1,DIVIDER)
	ui.label("Tab  切换分类     方向键 / 滚轮 / 点击选择",85,754,17,ui.DIM)
	if tab!=MONSTERS:
		pages.draw(ui,entries,cursor,tab==CARDS)
		var note="夜班中按 K 装配卡牌"
		if tab==RELICS:note="已开放 %d 件    /    其余为设计预览"%Market.RELICS.size()
		elif pages.draft:note="显示装配草稿    /    返回装配后按 Enter 保存"
		ui.label(note,785,754,17,ui.DIM)
	else:
		draw_monsters(ui)
	for i in entries.size():
		if i!=cursor and row(i).has_point(mouse):
			ui.draw_rect(row(i),ui.DIM,false,1)
			break

func draw_monsters(ui):
	var id=entries[cursor]
	var spec=Bestiary.BOOK[id]
	var tint=ui.MONSTER_COLORS[spec.kind]
	for i in entries.size():
		var key=entries[i]
		var item=Bestiary.BOOK[key]
		var box=row(i)
		var y=box.position.y+24
		var active=i==cursor
		var col=ui.MONSTER_COLORS[item.kind]
		if active:ui.draw_rect(box,col)
		ui.label("%02d"%(i+1),98,y,16,DARK if active else ui.DIM)
		ui.label(item.name,144,y,19,DARK if active else ui.INK,true)
		ui.label(Bestiary.TYPES[item.kind],254,y,16,DARK if active else col)
		if present.has(key):ui.label("在场 ×%d"%present[key],359,y,16,DARK if active else ui.GOLD,true)
	ui.rect(479,119,877,594,PANEL)
	ui.rect(479,119,4,594,tint)
	ui.label(Bestiary.TYPES[spec.kind]+"     /     "+Bestiary.TIERS[spec.tier-1],519,168,19,tint,true)
	ui.label(spec.name,516,232,46,ui.INK,true)
	ui.label(spec.site,519,276,20,ui.GOLD)
	ui.label(CATEGORY[spec.kind],519,328,18,ui.DIM)
	ui.draw_texture_rect_region(portrait,Rect2(1000,99,352,288),Rect2(0,144,176,144))
	ui.rect(519,370,795,1,DIVIDER)
	var speed="1.2 / 4.8" if id=="window" else "%.1f"%spec.speed
	var reach="8 / 4.6" if id=="monitor" else "%.2f"%spec.reach
	var extra=["落点半径  米",str(spec.get("radius",0))]
	if spec.kind==Bestiary.ILLUSION:extra=["扑速  米/秒",int(Bestiary.LUNGE_SPEED)]
	if spec.kind==Bestiary.ENERGY:extra=["弹速  米/秒",int(Bestiary.SHOT_SPEED)]
	var stats=[
		["生命",spec.hp],["攻击",spec.attack],["物抗",str(spec.physical)+"%"],
		["魔抗",str(spec.magic)+"%"],["固定减伤",spec.armor],
		["移速  米/秒",speed],["发动距离  米",reach],["前摇  秒","%.2f"%spec.windup],
		["间隔  秒","%.2f"%spec.recovery],extra]
	for i in stats.size():
		var x=519+163*(i%5)
		var y=404+78*floori(i/5.0)
		ui.label(stats[i][0],x,y,16,ui.DIM)
		ui.label(str(stats[i][1]),x,y+32,24,ui.INK,true)
	ui.rect(519,541,795,1,DIVIDER)
	ui.label(spec.skill,519,588,24,tint,true)
	ui.label(spec.tell,519,629,20,ui.INK)
	ui.label(spec.counter,519,674,20,ui.GOLD,true)
	if from_title:
		ui.label("全卡试玩    ·    直接进入对应场景",519,754,17,ui.DIM)
		ui.draw_rect(TRIAL,ui.GOLD)
		ui.mid("Enter    试招  /  "+spec.name,1228,751,19,DARK,true)
	else:
		ui.label("时间已暂停    ·    显示基础移速    ·    真伤忽略双抗与固定减伤",519,754,17,ui.DIM)
