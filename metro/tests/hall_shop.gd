extends SceneTree

# Run in isolation so the purchases cannot affect the campaign route test.
const NIGHT=preload("res://night.tscn")
var game

func _initialize():
	game=NIGHT.instantiate()
	root.add_child(game)
	call_deferred("run")

func press(code):
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=code
	game._unhandled_input(key)

func run():
	game.leave_intro()
	game.set_process(false)
	game.run_seed=41
	game.setup_run(game.run_seed,true)
	game.enter(1,2,0)
	assert(game.plan.hall.style=="Island" and game.coins==0)
	var initial_time=game.t
	game.at_site("shop")
	assert(game.pause=="shop")
	press(KEY_1)
	assert(game.coins==0 and game.medkits==0 and "还差" in game.shop_feedback)
	press(KEY_ESCAPE)
	assert(game.pause=="")
	game.clear_mobs()
	game.add_enemy(game.player.position+Vector3.RIGHT*0.1,0,0)
	game.attack()
	game.attack()
	assert(game.coins==1 and game.enemies.is_empty())
	game.coins+=10
	game.at_site("shop")
	press(KEY_1)
	assert(game.coins==9 and game.medkits==1)
	press(KEY_2)
	assert(game.coins==6 and game.strikes==game.Rules.START_CELLS+5)
	var item_id=game.shop_stock[2].item.id
	press(KEY_3)
	assert(game.coins==0 and item_id in game.loadout.gear and game.t==initial_time)
	press(KEY_E)
	game.coins=9
	game.buy(0)
	assert(game.coins==9)
	game.enter(2,2,1)
	game.at_site("shop")
	assert(game.coins==9 and game.shop_stock[2].item.id!=item_id)
	press(KEY_E)
	game.enter(1,2,1)
	game.at_site("shop")
	press(KEY_3)
	assert(game.coins==9 and game.loadout.gear.size()==1 and game.shop_feedback=="已售罄")
	press(KEY_ESCAPE)
	print("PASS kill coins, shop controls, insufficient funds, consumables, equipment, stock and revisit")
	quit()
