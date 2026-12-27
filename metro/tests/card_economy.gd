extends SceneTree
## godot --headless --quit-after 60 --script res://tests/card_economy.gd
const Night=preload("res://night.tscn")
const Program=preload("res://combat/weapon_program.gd")
const Pool=preload("res://combat/card_pool.gd")
const Items=preload("res://items.gd")
const Rules=preload("res://combat/session.gd")
const Market=preload("res://market.gd")
const Rail=preload("res://rail.gd")
const Rooms=preload("res://rooms.gd")
var g

func _initialize():
	call_deferred("run")

func press(key):
	var e=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	g._unhandled_input(e)

func mouse(point:Vector2,click:=false):
	var e=InputEventMouseButton.new() if click else InputEventMouseMotion.new()
	e.position=point*g.hud.size/Vector2(1440,810)
	if click:
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=true
	g._unhandled_input(e)
	if click:
		e.pressed=false
		g._unhandled_input(e)

func start(training:=false):
	g=Night.instantiate()
	root.add_child(g)
	g.set_process(false)
	g.setup_run(0)
	if training: press(KEY_T)
	else:
		press(KEY_ENTER)
		press(KEY_ENTER)

func hall(index:int):
	g.enter(index,Rooms.HALL,Rail.PLATFORMS[g.rail.primary(index)])

func count_cards() -> int:
	var total=0
	for n in g.battle.local_actor.inventory.values(): total+=n
	return total

# Exercise the same icon path as the storefront without a graphics device.
class IconProbe:
	var layers=[]
	var arrow=false
	func draw_texture_rect_region(texture,_dest,region):
		layers.append([texture,region])
	func draw_texture_rect(texture,_dest,_tile):
		layers.append([texture,Rect2()])
	func draw_rect(_dest,_color):
		arrow=true

func check_icons():
	var store=preload("res://ui/market_view.gd").new()
	var frames=preload("res://ui/icon_frames.gd")
	assert(frames.ATLAS.get_size()==Vector2(192,64))
	var cells={"卡牌":frames.CARD,"藏品":frames.MEDAL,"补给":frames.SUPPLY}
	for counter in ["shop","shop_alt","dealer"]:
		for dealer in Rail.DEALERS.size():
			var offers=Market.stock(0,0,counter,dealer)
			for i in offers.size():
				var probe=IconProbe.new()
				var offer=offers[i]
				store.icon(probe,offer,Vector2(48,48),96)
				assert(probe.arrow==(counter=="dealer" and i==1))
				if offer.kind=="装备":
					assert(probe.layers.size()==1 and probe.layers[0][0]==store.ATLAS)
				else:
					assert(probe.layers.size()==2)
					assert(probe.layers[0]==[frames.ATLAS,Rect2(cells[offer.kind]*64,0,64,64)])
					assert(probe.layers[1][0]!=frames.ATLAS)

func stock_tables():
	check_icons()
	var rail=Rail.new()
	var dealers={}
	var card_ids={}
	for n in 64:
		rail.generate(n)
		dealers[rail.dealer]=true
		var drawn=[]
		var relics_seen=[]
		for station in rail.roles.size():
			var counters=["shop","shop_alt","dealer"] if rail.roles[station]==Rail.Role.MARKET else ["shop"]
			for id in counters:
				var offers=Market.stock(n,station,id,rail.dealer)
				assert(offers[0].title!=offers[1].title)
				assert(offers[3].card in Pool.BASIC and offers[4].card in Pool.ADVANCED)
				for i in [3,4]:
					var key=offers[i].card
					assert(key not in drawn and key in Program.CARDS)
					drawn.append(key)
					card_ids[key]=true
				if id=="dealer":
					assert(offers[0].item.charges==0 and offers[1].item.charges==0)
					assert(offers[5].card in Pool.ADVANCED and offers[5].card not in drawn)
					drawn.append(offers[5].card)
				else:
					assert(offers[1].item.charges>0 and offers[5].relic not in relics_seen)
					relics_seen.append(offers[5].relic)
					assert(Market.RELICS[offers[5].relic].icon!=null)
		assert(drawn.size()==17 and relics_seen.size()==7)
	assert(dealers.size()==Rail.DEALERS.size() and card_ids.size()==Program.CARDS.size())
	print("PASS category icons, cabinet cells and dealer supplies, 64 nights, 512 counters, three dealers and all 20 cards")

func conditions():
	for key in Program.CARDS:
		if not Program.is_condition(key): continue
		var kit={"slots":[key,"guide","","",""],"sockets":{0:"round"}}
		assert(Program.valid("gun",kit))
		var a={"hp":10,"max_hp":50,"points":2,"capacity":2,"faulted":{"gun":true}}
		if key=="follow":
			kit={"slots":["guide",key,"guide","",""],"sockets":{1:"round"}}
		var on=Program.new().run("gun",kit,a,0)
		assert(on.errors.is_empty() and on.effects[-2].key=="round" and on.effects[-1].key=="guide")
		assert(on.points==2 and on.merges.is_empty() and on.side_paths.size()==1 and on.side_paths[0].points==1)
		a.hp=50
		a.points=0
		a.faulted.gun=false
		var off=Program.new().run("gun",{"slots":[key,"guide","","",""],"sockets":{0:"round"}},a,0)
		assert(off.errors.is_empty() and off.effects.size()==1 and off.effects[0].key=="guide" and off.merges.is_empty() and off.side_paths.is_empty())
		var fork={"slots":[key,"round","","guide","","guide"],"sockets":{}}
		assert(Program.valid("switch",fork))
		assert(Program.new().run("switch",fork,a,0).effects.size()==2)
	print("PASS six additive conditions, always-on original path, independent branch balances and switch join")

func tunnel_stock():
	var cells=0
	for i in 128:
		var choices=Items.cache_choices([],i)
		var other=Items.cache_choices(["hammer"],i)
		assert(choices[0].charges==0 and choices[1].charges==0)
		assert(choices[2].title==other[2].title)
		if choices[2].charges>0:
			cells+=1
			assert(choices[2].charges==8 and choices[2].coins==0)
		else:assert(choices[2].coins==3)
	for i in 3:assert(Items.hall_fallback(i).charges==0)
	assert(cells>0 and cells<128)
	print("PASS stable tunnel choice, ",cells," cell caches in 128 rooms, no cells in hall fallback")

func inventory():
	var r=Rules.new()
	for id in [1,2]: r.register_actor(id)
	var kits=Program.defaults()
	var checks={"kits":kits,"editing":true,"charm":0}
	kits.gun.slots=["ready","guide","","",""]
	kits.gun.sockets={0:"round"}
	assert(not r.submit(1,1,"equip",1,checks).ok)
	assert(r.snapshot(1).kits==Program.defaults())
	assert(r.acquire_card(1,"ready","chest1").total==2)
	assert(not r.submit(1,2,"equip",1,checks).ok)
	assert(r.acquire_card(1,"round","chest2").total==2)
	assert(r.acquire_card(1,"round","chest2").is_empty())
	assert(r.submit(1,3,"equip",1,checks).ok)
	assert(r.snapshot(2).inventory==Pool.START and r.snapshot(2).kits==Program.defaults())
	assert(r.acquire_card(1,"true","vendor",3).is_empty() and not r.snapshot(1).claimed.has("vendor"))
	assert(bytes_to_var(var_to_bytes(r.snapshot(1)))==r.snapshot(1))
	start()
	var arm=g.armory
	assert(count_cards()==7 and g.battle.local_actor.inventory==Pool.START)
	press(KEY_K)
	press(KEY_2)
	mouse(arm.options.round.get_center(),true)
	assert(arm.selected()=="guide" and "道岔枪" in arm.feedback)
	arm.put("round")
	assert(arm.selected()=="guide" and arm.available("round")==0)
	press(KEY_P)
	assert(arm.kit()==Program.defaults().gun)
	press(KEY_3)
	arm.select_slot(1,false)
	arm.put("")
	arm.select_slot(0,false)
	arm.put("")
	press(KEY_2)
	arm.put("ready")
	arm.select_slot(0,true)
	arm.put("round")
	arm.select_slot(1,false)
	arm.put("guide")
	assert(arm.available("round")==0 and arm.preview.effects.size()==2)
	arm.select_slot(0,false)
	arm.put("")
	assert(arm.available("ready")==1 and arm.available("round")==1)
	press(KEY_ESCAPE)
	assert(g.battle.local_actor.kits==Program.defaults() and count_cards()==7)
	g.free()
	start(true)
	press(KEY_K)
	assert(arm!=g.armory)
	arm=g.armory
	for i in 5:
		arm.select_slot(i,false)
		arm.put("true")
	press(KEY_ENTER)
	assert(g.battle.local_actor.kits.gun.slots.count("true")==5 and count_cards()==20)
	hall(0)
	g.coins=8
	g.at_site("shop")
	press(KEY_4)
	assert(g.coins==8 and g.shop_feedback=="全卡试玩")
	press(KEY_ESCAPE)
	g.at_site("gear")
	assert(g.box_cards.is_empty())
	press(KEY_1)
	assert(count_cards()==20 and g.battle.local_actor.claimed.is_empty())
	g.free()
	start()
	assert(count_cards()==7)
	print("PASS seven-card start, strict cross-weapon and socket counts, atomic edit, duplicate receipt and unlimited training")

func rewards():
	var station=g.rail.roles.find(Rail.Role.BATTLE)
	hall(station)
	for m in g.enemies.duplicate(): g.battle.strike(m,1,100,"hammer")
	assert(count_cards()==7 and g.threats.count(station,Rooms.HALL)==2)
	g.check_encounter()
	g.clear_test_room()
	assert(count_cards()==8 and g.found_card!="")
	hall(station)
	assert(count_cards()==8 and g.enemies.is_empty())
	g.threats.start(1)
	hall(station)
	g.player.position+=Vector3.RIGHT*6
	g.check_encounter()
	g.clear_test_room()
	assert(count_cards()==9)
	g.at_site("gear")
	var choices=g.box_cards.duplicate()
	assert(choices.size()==3 and choices[0] in Pool.BASIC and choices[1] in Pool.ADVANCED)
	assert(choices[2]!=choices[1] and choices[2]!=choices[0])
	press(KEY_ESCAPE)
	assert(count_cards()==9)
	g.at_site("gear")
	assert(g.box_cards==choices)
	mouse(g.hud.store.box_rect(1).get_center(),true)
	assert(g.found_card==choices[1] and count_cards()==10 and g.loadout.gear.size()==1)
	g.at_site("gear")
	assert(g.pause=="" and count_cards()==10)
	g.tunnel.room_id="test/room"
	g.enter(station,Rooms.SIDE,Rooms.TUNNEL)
	g.at_site("supply")
	var supply=g.box_cards[2]
	var cells=g.cards[2].charges
	var cash=g.cards[2].coins
	var before=[g.strikes,g.coins]
	press(KEY_ESCAPE)
	g.at_site("supply")
	assert(g.cards[2].charges==cells and g.cards[2].coins==cash)
	press(KEY_3)
	assert(count_cards()==11 and g.found_card==supply and g.strikes==before[0]+cells and g.coins==before[1]+cash)
	g.at_site("supply")
	assert(g.pause=="" and count_cards()==11)
	g.riding=g.rail.service(station,g.rail.primary(station),0,g.t)
	g.enter(station,Rooms.CAR,0)
	g.clear_mobs()
	g.add_enemy(g.player.position+Vector3.RIGHT,0,0)
	g.battle.strike(g.enemies[0],1,100,"hammer")
	assert(count_cards()==12)
	g.add_enemy(g.player.position+Vector3.RIGHT,0,0)
	g.battle.strike(g.enemies[0],1,100,"hammer")
	assert(count_cards()==12)
	g.riding={}
	print("PASS reserve enemies, clear once per phase, paired chest choice and cancel, tunnel supply, car reward once")

func purchases():
	var market=g.rail.roles.find(Rail.Role.MARKET)
	var seen=[]
	var owned=[]
	var initial=count_cards()
	g.coins=0
	for station in 6:
		hall(station)
		for counter in (["shop","shop_alt","dealer"] if station==market else ["shop"]):
			g.at_site(counter)
			assert(g.pause=="shop" and g.shop_stock.size()==6)
			var key=g.shop_stock[3].card
			var premium=g.shop_stock[4].card
			var last=g.shop_stock[5]
			assert(key not in seen and premium not in seen)
			seen.append_array([key,premium])
			if counter=="dealer":
				assert(last.card not in seen)
				seen.append(last.card)
			else:
				assert(last.relic not in owned)
				owned.append(last.relic)
			mouse(g.hud.store.tile(3).get_center())
			assert(g.shop_choice==3)
			press(KEY_ENTER)
			assert(g.coins==0 and "还差" in g.shop_feedback)
			g.coins=9
			mouse(g.hud.store.tile(3).get_center(),true)
			assert(g.coins==7 and g.shop_unavailable(g.shop_stock[3])=="已售罄")
			press(KEY_4)
			press(KEY_5)
			assert(g.coins==4)
			press(KEY_6)
			assert(g.coins==4-last.price)
			if counter=="dealer":
				assert(g.battle.local_actor.claimed.has(last.receipt))
				g.coins=0
			else:assert(g.battle.local_actor.relics.has(last.relic))
			press(KEY_ESCAPE)
			hall(station)
			g.at_site(counter)
			assert(g.shop_stock[3].card==key and g.shop_stock[5].title==last.title)
			for i in [3,4,5]: assert(g.shop_unavailable(g.shop_stock[i])=="已售罄")
			press(KEY_ESCAPE)
	assert(count_cards()==initial+17 and owned.size()==7)
	print("PASS all eight vendors, hover and click, insufficient funds, independent stock, receipts and return visits")

func relics():
	g.enter(2,Rail.PLATFORMS[g.rail.primary(2)],-1)
	g.clear_mobs()
	g.player.position=Vector3(0,0,3.2)
	g.yaw=0
	g.update_camera(1)
	var p=g.battle.local_actor
	g.stamina=0
	g.tired=true
	assert(g.clear_relics(true)==2 and g.stamina==26 and not g.tired)
	assert(g.clear_relics(true)==0)
	g.area=Rooms.HALL
	assert(g.clear_relics(false)==0)
	g.area=Rooms.WING
	assert(g.clear_relics(false)==2 and g.clear_relics(false)==0)
	g.area=Rail.PLATFORMS[g.rail.primary(2)]
	g.medkits=2
	g.hp=20
	assert(g.take_damage("train",20) and g.hp==10 and g.medkits==1)
	g.hp=50
	p.points=2
	g.strikes=0
	g.add_enemy(g.player.position+Vector3.RIGHT*3,2,0)
	assert(g.battle.input("slow"))
	for i in 2:
		g.battle.launch(g.player.position+Vector3.RIGHT*3,Vector3.LEFT,true,"test")
		g.battle.fly(0.1)
	assert(g.strikes==2)
	assert(g.battle.input("pulse") and g.enemies.is_empty())
	g.hit_stop=0
	g.battle.advance(6)
	g.add_enemy(g.player.position+Vector3.RIGHT*5,2,1)
	g.aim_cursor=g.art.camera.unproject_position(g.enemies[0].body.position+Vector3.UP*g.Battlefield.SHOT_HEIGHT)
	assert(g.battle.input("gun") and g.battle.input("basic"))
	g.battle.fly(0.32)
	assert(g.enemies.size()==1 and g.enemies[0].hp==10 and g.strikes==2)
	g.clear_mobs()
	g.add_enemy(g.player.position+Vector3.RIGHT*2,0,2)
	g.enemies[0].windup=0.3
	g.add_enemy(g.player.position+Vector3.RIGHT*4,1,3)
	g.battle.hammer()
	assert(g.enemies.size()==1 and g.enemies[0].hp==10)
	g.hp=10
	assert(not g.take_damage("enemy",10) and g.hp==0 and g.medkits==1)
	print("PASS all seven purchased relics, interruption, lethal protection and limited payouts")

func capture(folder:String):
	start()
	g.coins=8
	var market=g.rail.roles.find(Rail.Role.MARKET)
	hall(market)
	g.at_site("dealer")
	for page in ["vendor","shop_card","chest","inventory","branch","fork"]:
		match page:
			"vendor": mouse(g.hud.store.tile(5).get_center())
			"shop_card": mouse(g.hud.store.tile(4).get_center())
			"chest":
				press(KEY_6)
				press(KEY_ESCAPE)
				g.at_site("gear")
			"inventory":
				press(KEY_ESCAPE)
				press(KEY_K)
				press(KEY_2)
			"branch":
				press(KEY_3)
				g.armory.select_slot(0,false)
				press(KEY_DELETE)
				g.armory.select_slot(1,false)
				press(KEY_DELETE)
				press(KEY_2)
				g.armory.put("ready")
				g.armory.select_slot(0,true)
				g.armory.put("round")
				g.armory.select_slot(1,false)
				g.armory.put("guide")
				g.armory.select_slot(0,false)
			"fork":
				press(KEY_ESCAPE)
				press(KEY_K)
				press(KEY_3)
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		var path=folder.path_join(page+".png")
		var result=root.get_texture().get_image().save_png(path)
		assert(result==OK)
		print("Saved ",path)

func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			await capture(arg.trim_prefix("--shots="))
			g.free()
			quit()
			return
	conditions()
	stock_tables()
	tunnel_stock()
	inventory()
	rewards()
	purchases()
	relics()
	g.free()
	quit()
