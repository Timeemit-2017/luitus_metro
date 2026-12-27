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
var entries=Bestiary.BOOK.keys()
var cursor:=0
var present:Dictionary={}
var portrait:Texture2D
var from_title:=false

func select(index:int):
	cursor=posmod(index,entries.size())
	var id=entries[cursor]
	var actor=Art.monster_scene(id,Bestiary.BOOK[id].kind).instantiate()
	portrait=actor.clips.idle
	actor.free()

func open(g):
	from_title=g.pause=="intro"
	present.clear()
	var nearest=INF
	for m in g.enemies:
		present[m.species]=present.get(m.species,0)+1
		var distance=m.body.position.distance_squared_to(g.player.position)
		if distance<nearest:
			nearest=distance
			cursor=entries.find(m.species)
	select(cursor)
	g.pause="bestiary"

func row(i:int) -> Rect2:
	return Rect2(84,119+i*35,367,34)

func handle(g,e):
	if e is InputEventKey and e.pressed:
		if e.keycode in [KEY_N,KEY_ESCAPE] and not e.echo:
			g.pause="intro" if from_title else ""
		if from_title and e.keycode in [KEY_ENTER,KEY_KP_ENTER] and not e.echo:
			g.pause="intro"
			g.deploy(true,entries[cursor])
		if e.keycode in [KEY_UP,KEY_LEFT]:select(cursor-1)
		if e.keycode in [KEY_DOWN,KEY_RIGHT]:select(cursor+1)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:select(cursor-1)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:select(cursor+1)
		if e.button_index==MOUSE_BUTTON_LEFT:
			var pos=e.position*Vector2(1440,810)/g.hud.size.max(Vector2.ONE)
			for i in entries.size():
				if row(i).has_point(pos):select(i)
			if Rect2(1170,41,196,60).has_point(pos):g.pause="intro" if from_title else ""
			if from_title and Rect2(1100,722,256,44).has_point(pos):
				g.pause="intro"
				g.deploy(true,entries[cursor])

func draw(ui):
	var id=entries[cursor]
	var spec=Bestiary.BOOK[id]
	var tint=ui.MONSTER_COLORS[spec.kind]
	ui.rect(58,30,1324,750,DARK)
	ui.rect(58,30,1324,4,ui.GOLD)
	ui.label("异常观察簿",85,88,34,ui.INK,true)
	ui.label("夜班记录    /    %02d   —   %02d"%[cursor+1,entries.size()],316,85,18,ui.GOLD,true)
	ui.label("N  /  Esc    返回",1196,84,19,ui.INK,true)
	ui.rect(84,105,1272,1,DIVIDER)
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
	ui.label("↑ ↓   /   滚轮或点击选择",85,754,17,ui.DIM)
	if from_title:
		ui.label("全卡试玩    ·    直接进入对应场景",519,754,17,ui.DIM)
		ui.rect(1100,722,256,44,ui.GOLD)
		ui.mid("Enter    试招  /  "+spec.name,1228,751,19,DARK,true)
	else:
		ui.label("时间已暂停    ·    显示基础移速    ·    真伤忽略双抗与固定减伤",519,754,17,ui.DIM)
