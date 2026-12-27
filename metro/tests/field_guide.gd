extends SceneTree
## godot --headless --quit-after 120 --script res://tests/field_guide.gd
const Night=preload("res://night.tscn")
const Market=preload("res://market.gd")
const Catalog=preload("res://ui/relic_catalog.gd")
const Program=preload("res://combat/weapon_program.gd")
const Pool=preload("res://combat/card_pool.gd")
var g
var book

func _initialize():
	call_deferred("run")

func press(code,shift:=false):
	var e=InputEventKey.new()
	e.keycode=code
	e.shift_pressed=shift
	e.pressed=true
	g._unhandled_input(e)

func mouse(box:Rect2,button:=MOUSE_BUTTON_LEFT):
	var pos=box.get_center()*g.hud.size/Vector2(1440,810)
	var move=InputEventMouseMotion.new()
	move.position=pos
	g._unhandled_input(move)
	if not button:return
	var e=InputEventMouseButton.new()
	e.position=pos
	e.button_index=button
	e.pressed=true
	g._unhandled_input(e)
	e.pressed=false
	g._unhandled_input(e)

func title():
	var before=g.battle.state()
	mouse(g.dispatch.nav_rect(g.dispatch.NAV.find("夜班图鉴")))
	assert(book.from_title and book.present.is_empty() and book.pages.actor.is_empty())
	assert(book.entries.size()==17)
	press(KEY_TAB)
	assert(book.entries==Program.CARDS.keys() and book.entries.size()==20)
	press(KEY_DOWN)
	press(KEY_RIGHT)
	assert(book.cursor==6)
	mouse(book.row(0),MOUSE_BUTTON_WHEEL_DOWN)
	assert(book.cursor==7)
	press(KEY_ENTER)
	mouse(book.TRIAL)
	assert(g.pause=="bestiary")
	mouse(book.tab_rect(book.RELICS))
	assert(book.entries.size()==25 and Market.RELICS.size()==8)
	for key in book.entries:
		var source=Market.RELICS if Market.RELICS.has(key) else Catalog.PREVIEWS
		assert(book.pages.relics[key]==source[key] and source[key].icon.get_width()>0)
		assert(source[key].tip!="" and Catalog.HINTS.has(key))
	mouse(book.row(24))
	assert(book.entries[book.cursor]=="X5")
	press(KEY_ENTER)
	assert(g.pause=="bestiary")
	press(KEY_TAB,true)
	assert(book.tab==book.CARDS and book.cursor==7)
	press(KEY_3)
	assert(book.cursor==24)
	press(KEY_DOWN)
	assert(book.cursor==4)
	mouse(book.BACK)
	assert(g.pause=="intro" and g.battle.state()==before and g.t==0.0)
	print("PASS all three catalogs, 25 relic icons, preview isolation, tab memory, grid, wheel and trial guard")

func browsing():
	mouse(g.dispatch.nav_rect(0))
	press(KEY_N)
	press(KEY_1)
	press(KEY_ENTER)
	assert(g.pause=="bestiary" and not book.from_title)
	press(KEY_ESCAPE)
	assert(g.pause=="prep")
	press(KEY_ENTER)
	var before=g.battle.state()
	press(KEY_TAB)
	mouse(g.dispatch.MAP_GUIDE)
	assert(g.pause=="bestiary")
	press(KEY_2)
	assert(book.pages.actor.inventory==Pool.START and book.pages.occupied==Pool.used(before.kits))
	for category in 3:
		press(KEY_1+category)
		for i in book.entries.size():
			mouse(book.row(i))
			assert(book.cursor==i)
			g._process(1.0)
			await process_frame
	press(KEY_N)
	assert(g.pause=="map" and g.battle.state()==before and g.t==0.0)
	press(KEY_TAB)
	assert(g.pause=="")
	print("PASS prep, map, all 62 selections, frozen clock and unchanged combat state")

func shop():
	g.enter(0,g.Rooms.HALL,g.Rail.PLATFORMS[g.rail.primary(0)])
	g.coins=20
	g.at_site("shop")
	for i in [3,4,5]:
		g.shop_choice=i
		var offer=g.shop_stock[i]
		var before=g.battle.state()
		press(KEY_N)
		assert(g.pause=="bestiary" and book.entries[book.cursor]==offer.get("card",offer.get("relic")))
		press(KEY_ENTER)
		press(KEY_ESCAPE)
		assert(g.pause=="shop" and g.shop_choice==i and g.battle.state()==before)
	var key=g.shop_stock[5].relic
	press(KEY_6)
	press(KEY_N)
	assert(book.pages.actor.relics.has(key) and g.coins==20-Market.RELIC_PRICE)
	press(KEY_N)
	press(KEY_ESCAPE)
	g.at_site("gear")
	var choices=g.box_cards.duplicate()
	press(KEY_N)
	assert(book.tab==book.CARDS and book.entries[book.cursor] in choices)
	press(KEY_N)
	assert(g.pause=="gear" and g.box_cards==choices)
	press(KEY_ESCAPE)
	print("PASS direct lookup at shop and chest, owned status, no extra purchases or claims")

func draft():
	var before=g.battle.state()
	press(KEY_K)
	var arm=g.armory
	arm.put("twice")
	arm.select_slot(1,false)
	arm.put("swing")
	var edit=arm.actor.duplicate(true)
	mouse(arm.options.twice,0)
	press(KEY_N)
	assert(book.entries[book.cursor]=="twice" and book.pages.draft)
	assert(book.pages.actor==edit and book.pages.occupied.twice==1)
	press(KEY_3)
	press(KEY_ENTER)
	press(KEY_ESCAPE)
	assert(g.pause=="cards" and arm.actor==edit and g.battle.state()==before)
	mouse(arm.relic_rect(0),0)
	press(KEY_N)
	assert(book.tab==book.RELICS and book.entries[book.cursor]==edit.relics.keys()[0])
	press(KEY_N)
	press(KEY_ESCAPE)
	assert(g.battle.state()==before and g.pause=="")
	print("PASS draft and relic lookup without saving, discarding or changing real inventory")

func run():
	g=Night.instantiate()
	root.add_child(g)
	g.set_process(false)
	g.setup_run(0)
	book=g.guide
	title()
	await browsing()
	shop()
	draft()
	g.free()
	quit()
