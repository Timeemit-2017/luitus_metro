extends RefCounted
## Paused field notes. Never spawns a live enemy or reveals untriggered reserves.
const Bestiary=preload("res://combat/bestiary.gd")
const Art=preload("res://art.gd")
const PANEL=Color("101e27")
const DIVIDER=Color("35434a")
const DARK=Color("081118")
const CATEGORY=[
	"受击时动作中断，无法被击退。",
	"可被击退。带甲时，前摇期间失去固定减伤。",
	"引导弹直击时产生共振。缓滞场可消除敌弹。"]
const Workbench=preload("res://ui/guide_workbench.gd")
const BENCH=Rect2(966,45,190,49)
const Pages=preload("res://ui/collection_pages.gd")
const Program=preload("res://combat/weapon_program.gd")
const Market=preload("res://market.gd")
const TABS=["怪物","卡牌","藏品","术语文档"]
enum { MONSTERS, CARDS, RELICS, DOCS }
const BACK=Rect2(1168,45,188,49)
const TRIAL=Rect2(1100,722,256,44)
const PORTRAIT_REGION=Rect2(24,152,128,128)
const COLUMNS=Pages.COLUMNS
const ROWS=Pages.ROWS
var workbench:Workbench
var pages=Pages.new()
var books=[Bestiary.BOOK.keys(),Program.CARDS.keys(),pages.relics.keys(),Pages.Terms.BOOK.keys()]
var tab:=MONSTERS
var entries=books[tab]
var positions:=[0,0,0,0]
var scroll_rows:=[0,0,0,0]
var scroll_row:int:
	get:return scroll_rows[tab]
	set(value):scroll_rows[tab]=clampi(value,0,max_scroll())
var cursor:=0
var present:Dictionary={}
var sheets:Dictionary={}
var portrait:Texture2D:
	get:return sheet(entries[cursor]) if tab==MONSTERS else null
var from_title:=false
var return_to:=""
var origin:=-1

func sheet(id:String) -> Texture2D:
	var scene=Art.monster_scene(id,Bestiary.BOOK[id].kind)
	if not sheets.has(scene):
		var actor=scene.instantiate()
		sheets[scene]=actor.clips.idle
		actor.free()
	return sheets[scene]

func max_scroll() -> int:
	return maxi(0,ceili(float(entries.size())/COLUMNS)-ROWS)

func is_visible(i:int) -> bool:
	var first=scroll_row*COLUMNS
	return i>=first and i<mini(first+ROWS*COLUMNS,entries.size())

func select(index:int):
	pages.links.targets.clear()
	cursor=posmod(index,entries.size())
	positions[tab]=cursor
	var line=floori(float(cursor)/COLUMNS)
	scroll_row=clampi(scroll_row,line-ROWS+1,line)

func move_vertical(step:int):
	var column=cursor%COLUMNS
	var lines=ceili(float(entries.size()-column)/COLUMNS)
	var line=posmod(floori(float(cursor)/COLUMNS)+step,lines)
	select(line*COLUMNS+column)

func switch_tab(index:int,focus:=""):
	pages.links.targets.clear()
	tab=posmod(index,books.size())
	if tab!=DOCS:origin=-1
	entries=books[tab]
	# A manual scroll can leave the selected item off screen. Restore both
	# independently unless the caller explicitly requested a specific entry.
	cursor=positions[tab]
	if focus in entries:select(entries.find(focus))

func back(g):
	if origin>=0:switch_tab(origin)
	else:close(g)

func open(g):
	origin=-1
	pages.links.pointer=g.hud.get_local_mouse_position()*Vector2(1440,810)/g.hud.size.max(Vector2.ONE)
	return_to=g.pause
	from_title=return_to=="intro"
	pages.snapshot(g)
	present.clear()
	var nearest=INF
	var focus=""
	if not pages.actor.is_empty():
		for m in g.enemies:
			present[m.species]=present.get(m.species,0)+1
			var distance=m.body.position.distance_squared_to(g.player.position)
			if distance<nearest:
				nearest=distance
				focus=m.species
	var first=MONSTERS if from_title or not present.is_empty() else tab
	if return_to=="cards":
		focus=g.armory.inspected_relic()
		first=RELICS if focus!="" else CARDS
		if first==CARDS:focus=g.armory.inspected_card()
	elif return_to=="gear" and not g.box_cards.is_empty():
		first=CARDS
		focus=g.box_cards[0]
		var mouse=pages.links.pointer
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

func open_bench(g):
	pages.links.targets.clear()
	if workbench==null:
		workbench=Workbench.new()
		workbench.setup(pages.actor,g.armory.index if pages.draft else -1)
	workbench.active=true
	workbench.pointer=pages.links.pointer

func close(g):
	workbench=null
	pages.links.targets.clear()
	origin=-1
	g.pause=return_to
	g.release_attack=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_SPACE)
	g.sync_mouse()

func try_monster(g):
	if not from_title or tab!=MONSTERS:return
	close(g)
	g.deploy(true,entries[cursor])

func tab_rect(i:int) -> Rect2:
	return Rect2(262+176*i,45,165,49)

func row(i:int) -> Rect2:
	return pages.tile(i,scroll_row)

func visible_indices() -> Array:
	var first=scroll_row*COLUMNS
	return range(first,mini(first+COLUMNS*ROWS,entries.size()))

func handle(g,e):
	if e is InputEventMouse:
		pages.links.pointer=e.position*Vector2(1440,810)/g.hud.size.max(Vector2.ONE)
	if workbench!=null and workbench.active:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_N:close(g)
		else:workbench.handle(g,e)
		return
	if e is InputEventKey and e.pressed:
		match e.keycode:
			KEY_UP:move_vertical(-1)
			KEY_DOWN:move_vertical(1)
			KEY_LEFT:select(cursor-1)
			KEY_RIGHT:select(cursor+1)
		if e.echo:return
		match e.keycode:
			KEY_N:close(g)
			KEY_ESCAPE:back(g)
			KEY_ENTER,KEY_KP_ENTER:try_monster(g)
			KEY_1,KEY_2,KEY_3,KEY_4:switch_tab(e.keycode-KEY_1)
			KEY_5:open_bench(g)
			KEY_TAB:switch_tab(tab+(-1 if e.shift_pressed else 1))
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:scroll_row-=1
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:scroll_row+=1
		if e.button_index!=MOUSE_BUTTON_LEFT:return
		var pos=pages.links.pointer
		if BENCH.has_point(pos):
			open_bench(g)
			return
		if BACK.has_point(pos):
			back(g)
			return
		var term=pages.links.at(pos)
		if term!="":
			origin=tab
			switch_tab(DOCS,term)
			return
		for i in TABS.size():
			if tab_rect(i).has_point(pos):
				switch_tab(i)
				return
		for i in visible_indices():
			if row(i).has_point(pos):
				select(i)
				return
		if TRIAL.has_point(pos):try_monster(g)

func draw(ui):
	if workbench!=null and workbench.active:
		workbench.draw(ui)
		return
	ui.rect(58,30,1324,750,DARK)
	ui.rect(58,30,1324,4,ui.GOLD)
	ui.label("夜班图鉴",85,83,34,ui.INK,true)
	pages.links.targets.clear()
	var mouse=pages.links.pointer
	for i in TABS.size():
		var box=tab_rect(i)
		var active=i==tab
		var ink=DARK if active else ui.INK
		var x=box.position.x
		ui.draw_rect(box,ui.GOLD if active else (DIVIDER if box.has_point(mouse) else PANEL))
		ui.label(str(i+1),x+12,76,16,DARK if active else ui.DIM,true)
		ui.mid(TABS[i],x+80,77,21,ink,true)
		ui.label("%02d"%books[i].size(),x+131,76,16,ink)
	ui.draw_rect(BENCH,DIVIDER if BENCH.has_point(mouse) else PANEL)
	ui.draw_rect(BENCH,ui.AQUA,false,2)
	ui.mid("5    武器装配台",BENCH.get_center().x,77,20,ui.AQUA,true)
	if BACK.has_point(mouse):ui.draw_rect(BACK,DIVIDER)
	ui.mid("Esc    返回条目" if origin>=0 else "N  /  Esc    返回",BACK.get_center().x,77,19,ui.INK,true)
	ui.rect(84,105,1272,1,DIVIDER)
	ui.label("滚轮  滚动列表      点击  查看详情      悬停下划线术语看简释，点击查阅文档",85,754,17,ui.DIM)
	draw_grid(ui,mouse)
	if tab==DOCS:
		pages.term_detail(ui,entries[cursor],cursor)
		ui.label("Esc  返回原条目      N  关闭图鉴" if origin>=0 else "Tab  切换分类      方向键  选择术语",785,754,17,ui.DIM)
	elif tab!=MONSTERS:
		if tab==CARDS:pages.card_detail(ui,entries[cursor])
		else:pages.relic_detail(ui,entries[cursor])
		var note="点击技力或武器图标查阅文档    /    夜班中按 K 装卡"
		if tab==RELICS:note="已开放 %d 件    /    其余为设计预览"%Market.RELICS.size()
		elif pages.draft:note="显示装配草稿    /    返回装配后按 Enter 保存"
		ui.label(note,785,754,17,ui.DIM)
	else:
		draw_monsters(ui)
	pages.links.tooltip(ui)

func draw_portrait(ui,texture:Texture2D,center:Vector2,side:int):
	var size=Vector2.ONE*side
	ui.draw_texture_rect_region(texture,Rect2(center-size/2,size),PORTRAIT_REGION)

func draw_grid(ui,mouse:Vector2):
	for i in visible_indices():
		var box=row(i)
		var key=entries[i]
		if tab==DOCS:
			pages.term_tile(ui,box,i==cursor,box.has_point(mouse),key,i)
			continue
		if tab!=MONSTERS:
			pages.draw_item(ui,box,i==cursor,box.has_point(mouse),key,tab==CARDS)
			continue
		var item=Bestiary.BOOK[key]
		var tint=ui.MONSTER_COLORS[item.kind]
		var mark="在场 ×%d"%present[key] if present.has(key) else ""
		var tag="%02d  %s"%[i+1,Bestiary.TYPES[item.kind]]
		pages.frame(ui,box,i==cursor,box.has_point(mouse),tint,tag,mark,item.name)
		draw_portrait(ui,sheet(key),pages.icon_center(box),Pages.ICON_SIDE)
	var end=max_scroll()
	if end>0:
		var track=Rect2(Pages.GRID.end.x+14,Pages.GRID.position.y,5,Pages.GRID.size.y)
		var height=roundf(track.size.y*ROWS/(end+ROWS))
		var offset=roundf((track.size.y-height)*scroll_row/end)
		ui.draw_rect(track,DIVIDER)
		ui.rect(track.position.x,track.position.y+offset,track.size.x,height,ui.GOLD)

func draw_monsters(ui):
	var id=entries[cursor]
	var spec=Bestiary.BOOK[id]
	var tint=ui.MONSTER_COLORS[spec.kind]
	pages.heading(ui,spec.name,Bestiary.TYPES[spec.kind]+"     /     "+Bestiary.TIERS[spec.tier-1],spec.site,tint)
	draw_portrait(ui,portrait,Pages.ART_CENTER,Pages.ART_SIDE)
	pages.links.write(ui,CATEGORY[spec.kind],817,310,17,ui.DIM)
	var speed="1.2 / 4.8" if id=="window" else "%.1f"%spec.speed
	var reach="8 / 4.6" if id=="monitor" else "%.2f"%spec.reach
	var extra=["落点半径  米",str(spec.get("radius",0))]
	if spec.kind==Bestiary.ILLUSION:extra=["扑速  米/秒",int(Bestiary.LUNGE_SPEED)]
	if spec.kind==Bestiary.ENERGY:extra=["弹速  米/秒",int(Bestiary.SHOT_SPEED)]
	var stats=[
		["生命",spec.hp],["攻击",spec.attack],["物理抗性",str(spec.physical)+"%"],
		["法术抗性",str(spec.magic)+"%"],["固定减伤",spec.armor],
		["移速  米/秒",speed],["发动距离  米",reach],["前摇  秒","%.2f"%spec.windup],
		["攻击间隔  秒","%.2f"%spec.recovery],extra]
	for i in stats.size():
		var x=817+103*(i%5)
		var y=360+68*floori(i/5.0)
		pages.links.write(ui,stats[i][0],x,y,15,ui.DIM)
		ui.label(str(stats[i][1]),x,y+29,21,ui.INK,true)
	ui.rect(817,480,506,1,DIVIDER)
	ui.label(spec.skill,817,521,23,tint,true)
	pages.links.write(ui,spec.tell,817,559,19,ui.INK)
	pages.links.write(ui,spec.counter,817,641,19,ui.GOLD,true)
	if from_title:
		ui.label("全卡试玩   ·   进入对应场景",785,754,17,ui.DIM)
		ui.draw_rect(TRIAL,ui.GOLD)
		ui.mid("Enter    试招  /  "+spec.name,1228,751,19,DARK,true)
	else:
		ui.label("时间已暂停    ·    移速和攻击间隔均为基础值",785,754,17,ui.DIM)
