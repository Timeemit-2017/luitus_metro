extends SceneTree
## godot --headless --script res://tests/weapon_cards.gd
const Program = preload("res://combat/weapon_program.gd")
const Rules = preload("res://combat/session.gd")
const NIGHT = preload("res://night.tscn")
var g

func _initialize():
	call_deferred("run")

func press(key):
	var e=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	g._unhandled_input(e)

func click(rect:Rect2):
	mouse_button(rect.get_center(),true)
	mouse_button(rect.get_center(),false)

func mouse_button(pos:Vector2, down:bool, button:=MOUSE_BUTTON_LEFT):
	var e=InputEventMouseButton.new()
	e.button_index=button
	e.position=pos*g.hud.size/Vector2(1440,810)
	e.pressed=down
	g._unhandled_input(e)

func drag_card(from:Rect2, to:Rect2, drop:=true):
	mouse_button(from.get_center(),true)
	var e=InputEventMouseMotion.new()
	e.button_mask=MOUSE_BUTTON_MASK_LEFT
	e.position=to.get_center()*g.hud.size/Vector2(1440,810)
	g._unhandled_input(e)
	assert(g.armory.dragging())
	if drop: mouse_button(to.get_center(),false)

func simulate(slots:Array, points:=2, charm:=0, hp:=50, sockets:={}) -> Dictionary:
	var frame={3:"hammer",5:"gun",6:"switch"}[slots.size()]
	var kit={"slots":slots,"sockets":sockets}
	assert(Program.valid(frame,kit))
	var actor={"points":points,"capacity":2,"hp":hp,"max_hp":50}
	return Program.new().run(frame,kit,actor,charm)

func keys(result) -> Array:
	return result.effects.map(func(effect):return effect.key)

func bonuses(result) -> Array:
	return result.effects.map(func(effect):return effect.amp)

func side(slot:int,main:int,points:int)->Dictionary:
	return {"slot":slot,"main":main,"points":points}

func amplifier():
	assert(Program.FRAMES.hammer.amplifier==0)
	assert(Program.amplify_bonus("")==0 and Program.amplify_bonus("guide")==0)
	assert(bonuses(simulate(["swing","smash","chime"]))==[10,0,0])
	assert(bonuses(simulate(["smash","swing",""]))==[20,0])
	assert(bonuses(simulate(["chime","",""]))==[10])
	assert(bonuses(simulate(["long","smash","swing"]))==[10,0])
	assert(bonuses(simulate(["twice","boost","swing"]))==[10,0])
	assert(bonuses(simulate(["ready","swing",""],2,0,50,{0:"smash"}))==[10,0])
	assert(bonuses(simulate(["while","ready","swing"],2,0,50,{1:"smash"}))==[10,0,0])
	assert(bonuses(simulate(["low","swing",""],2,0,50,{0:"smash"}))==[0])
	assert(bonuses(simulate(["smash","swing",""],0,1))==[0])
	assert(bonuses(simulate(["","swing",""],2,1))==[0])
	assert(bonuses(simulate(["guide","round","","",""]))==[0,0])
	assert(bonuses(simulate(["","guide","","round","",""]))==[0,0])
	print("PASS amplifier scope across verbs, modifiers, conditions, loops, bypasses and gun frames")

func logic():
	var powers={"swing":10,"smash":30,"chime":30,"guide":10,"round":30,"info":40,"true":40}
	for key in powers:
		assert(Program.CARDS[key].power==powers[key])
	assert(Rules.projectile_power(10,"guide",2,false)==30)
	assert(Rules.projectile_power(10,"guide",2,true)==20)
	assert(Rules.projectile_power(10,"guide",1,true)==10)
	assert(Rules.projectile_power(23,"round",1,true)==13)
	assert(Rules.half_power(Rules.projectile_power(50,"round",1,true))==20)
	assert(keys(simulate(["low","swing",""],2,0,25,{0:"chime"}))==["chime","swing"])
	assert(keys(simulate(["low","swing",""],2,0,26,{0:"chime"}))==["swing"])
	var a=simulate(["twice","ready","guide","",""],1,0,50,{1:"round"})
	var b=simulate(["ready","round","guide","",""],1,0,50,{0:"round"})
	assert(a.errors.is_empty() and keys(a)==["round","round","guide"] and a.points==1)
	assert(a.start_points==1 and a.branches==[1] and a.merges.is_empty())
	assert(a.side_paths==[side(1,1,0),side(1,1,0)])
	assert(b.errors.is_empty() and keys(b)==["round","round","guide"] and b.points==0)
	assert(b.side_paths==[side(0,1,0)] and b.merges.is_empty())
	a=simulate(["splash","twice","round","follow","guide"],2,0,50,{3:"guide"})
	assert(a.effects[0].splash and a.effects[1].splash and not a.effects[2].splash and a.effects.size()==4)
	assert(a.points==0 and a.errors.is_empty() and a.side_paths==[side(3,0,2)] and a.merges.is_empty())
	a=simulate(["wounded","swing",""])
	assert(keys(a)==["swing"] and a.errors.is_empty() and a.side_paths.is_empty())
	a=simulate(["wounded","swing",""],2,0,40)
	assert(a.errors[0].code=="null" and a.errors[0].child and a.effects.is_empty())
	assert(a.side_paths==[side(0,2,2)] and a.merges.is_empty() and a.points==2)
	a=simulate(["wounded","swing",""],2,0,40,{0:"chime"})
	assert(keys(a)==["chime","swing"] and a.points==2 and a.side_paths==[side(0,2,1)])
	a=simulate(["low","boost","swing"],2,0,20,{0:"swing"})
	assert(a.points==1 and keys(a)==["swing","swing"] and a.effects[1].power==30)
	a=simulate(["guide","","round","",""])
	assert(a.errors[0].slot==1 and keys(a)==["guide"])
	a=simulate(["splash","","","",""])
	assert(a.errors[0].code=="null" and a.effects.is_empty())
	print("PASS prefix scope, independent balances, dynamic guards, missing operands, empty sockets and skipped branches")

func merge(slot:int,main:int,branch:int)->Dictionary:
	return {"slot":slot,"main":main,"branch":branch,"points":mini(main,branch)}

func route_balances():
	for key in Program.CARDS:
		if Program.is_condition(key): assert(not Program.CARDS[key].joins_parent)
	# Check the current lane first, then fund the child from the trigger.
	var a=simulate(["round","ready","round","",""],2,0,50,{1:"true"})
	assert(keys(a)==["round","true","round"] and a.points==0 and a.errors.is_empty())
	assert(a.side_paths==[side(1,1,0)] and a.merges.is_empty())
	a=simulate(["round","full","round","ready","guide"],2,0,50,{1:"guide",3:"guide"})
	assert(keys(a)==["round","round","guide"] and a.points==0 and a.side_paths.is_empty())
	a=simulate(["true","follow","true","",""],2,0,50,{1:"guide"})
	assert(keys(a)==["true","guide"] and a.points==0 and a.side_paths==[side(1,0,2)])
	assert(a.errors[0].code=="points" and a.errors[0].slot==2)
	# Repeating a condition creates a fresh child without draining the caller.
	a=simulate(["thrice","wounded","guide","",""],2,0,40,{1:"true"})
	assert(keys(a)==["true","true","true","guide"] and a.points==2 and a.errors.is_empty())
	assert(a.side_paths==[side(1,2,0),side(1,2,0),side(1,2,0)] and a.merges.is_empty())
	a=simulate(["thrice","ready","guide","",""],2,0,50,{1:"true"})
	assert(keys(a)==["true","true","true","guide"] and a.points==2 and a.side_paths.size()==3)
	a=simulate(["thrice","ready","guide","",""],2,0,50,{1:"round"})
	assert(keys(a)==["round","round","round","guide"] and a.points==2)
	assert(a.side_paths==[side(1,2,1),side(1,2,1),side(1,2,1)])
	# The chime is still the first amplified effect, but only smash charges the main lane.
	a=simulate(["full","smash",""],2,0,50,{0:"chime"})
	assert(keys(a)==["chime","smash"] and a.side_paths==[side(0,2,1)] and a.points==1)
	assert(a.errors.is_empty() and bonuses(a)==[10,0])
	a=simulate(["round","follow","round","",""],1,0,50,{1:"true"})
	assert(a.start_points==1 and a.points==0 and a.errors[0].child and a.merges.is_empty())
	assert(a.side_paths==[side(1,0,1)])
	assert(keys(a)==["round"] and a.errors[0].code=="points")
	print("PASS independent socket balances, repeated guards and unchanged caller SP on success or failure")

func branches():
	var slots=["full","info","","guide","","round"]
	assert(keys(simulate(slots))==["info","guide","round"])
	assert(keys(simulate(slots,1))==["guide","round"])
	assert(keys(simulate(slots,0))==["guide"])
	var a=simulate(["","splash","round","full","","guide"],2,0,50,{3:"true"})
	assert(keys(a)==["round","true","guide"] and a.points==1 and not a.effects.back().splash)
	assert(a.side_paths==[side(3,2,0)] and a.merges==[merge(0,2,1)])
	a=simulate(["ready","","","guide","","guide"],0)
	assert(a.errors.is_empty() and keys(a)==["guide","guide"])
	a=simulate(["ready","","","guide","","guide"])
	assert(a.errors[0].slot==1 and a.errors[0].code=="null" and a.effects.is_empty())
	a=simulate(["","guide","splash","info","","guide"],2,1)
	assert(a.errors[0].bypassed and keys(a)==["guide","info","guide"])
	assert(not a.effects[1].splash)
	print("PASS selected and unconditional forks, skipped nulls, independent SP, expression boundaries and single join")

func switch_merges():
	var preset=Program.example("switch",4)
	var a=simulate(preset.slots)
	assert(keys(a)==["true","round","guide"] and a.errors.is_empty() and a.points==0)
	assert(a.start_points==2 and a.join_points==0)
	assert(a.merges==[{"slot":0,"main":1,"branch":0,"points":0}] and a.side_paths.is_empty())
	preset.slots[5]="info"
	a=simulate(preset.slots)
	assert(keys(a)==["true","round"] and a.join_points==0 and a.points==0)
	assert(a.errors.size()==1 and a.errors[0].code=="points" and a.errors[0].slot==5)
	assert(a.merges==[merge(0,1,0)] and is_equal_approx(a.extra_delay,Program.EXTRA_DELAY))
	# Neither a free upper nor a free lower lane can erase a paid shot.
	for slots in [["","guide","","round","",""],["","round","","guide","",""]]:
		a=simulate(slots)
		assert(a.errors.is_empty() and a.join_points==1 and a.points==1 and a.merges[0].points==1)
	a=simulate(["","round","","info","",""])
	assert(keys(a)==["round","info"] and a.merges==[merge(0,1,1)] and a.points==1)
	a=simulate(["","round","","true","",""])
	assert(keys(a)==["round","true"] and a.merges==[merge(0,0,1)] and a.points==0)
	a=simulate(["","true","","true","",""])
	assert(keys(a)==["true","true"] and a.merges==[merge(0,0,0)] and a.points==0)
	a=simulate(["full","guide","","round","",""],1)
	assert(keys(a)==["round"] and a.merges.is_empty() and a.points==0)
	# Sockets on both lanes and on slot 6 are terminal. Only the switch's
	# built-in lanes meet, before interpreting the final socket.
	a=simulate(["","round","follow","true","follow","follow"],2,0,50,{2:"info",4:"info",5:"true"})
	assert(keys(a)==["round","info","true","info","true"] and a.points==0 and a.errors.is_empty())
	assert(a.join_points==0 and a.merges==[merge(0,0,1)])
	assert(a.side_paths==[side(2,1,1),side(4,0,1),side(5,0,0)])
	assert(a.branches==[2,4,5] and a.visited==[0,1,2,3,4,5])
	a=simulate(["","round","follow","true","follow","ready"],2,0,50,{2:"info",4:"info",5:"true"})
	assert(keys(a)==["round","info","true","info"] and a.merges==[merge(0,0,1)] and a.points==0)
	assert(a.side_paths==[side(2,1,1),side(4,0,1)])
	a=simulate(["full","round","ready","guide","full","ready"],2,0,50,{2:"true",4:"true",5:"true"})
	assert(keys(a)==["round","true","guide","true","true"] and a.errors.is_empty())
	assert(a.join_points==1 and a.points==1 and a.merges==[merge(0,2,1)])
	assert(a.side_paths==[side(2,1,0),side(4,2,0),side(5,1,0)])
	a=simulate(["full","true","","ready","","ready"],1,0,50,{3:"round",5:"info"})
	assert(keys(a)==["round","info"] and a.points==1 and a.join_points==1)
	assert(a.merges.is_empty() and a.side_paths==[side(3,1,0),side(5,1,0)])
	print("PASS switch minimum at the physical join only, disabled gate and ordered sockets on both lanes and slot 6")

func interrupted_routes():
	var a=simulate(["round","ready","guide","",""],2,1)
	assert(a.errors[0].bypassed and a.merges.is_empty() and a.points==1 and keys(a)==["round","guide"])
	assert(a.side_paths==[side(1,1,2)])
	a=simulate(["round","boost","ready","guide",""],2,2,50,{2:"true"})
	assert(a.errors[0].code=="points" and a.merges.is_empty() and a.refund==1 and a.points==2)
	assert(keys(a)==["round"] and a.side_paths==[side(2,1,2)])
	a=simulate(["ready","","guide","",""],2,2,50,{0:"true"})
	assert(keys(a)==["true"] and a.errors[0].code=="null" and a.side_paths==[side(0,2,0)])
	assert(a.points==2 and a.refund==0 and a.merges.is_empty())
	a=simulate(["ready","","guide","",""],2,2,50,{0:"guide"})
	assert(keys(a)==["guide"] and a.errors[0].code=="null" and a.side_paths==[side(0,2,2)])
	assert(a.points==2 and a.refund==0)
	a=simulate(["","ready","","round","","guide"],2,1)
	assert(keys(a)==["round","guide"] and a.errors[0].bypassed and a.points==1)
	assert(a.side_paths==[side(1,2,2)] and a.merges.is_empty())
	a=simulate(["","guide","","round","","ready"],2,2)
	assert(a.join_points==1 and a.merges==[merge(0,1,2)] and a.side_paths==[side(5,1,2)])
	assert(a.errors[0].child and a.refund==1 and a.points==2)
	a=simulate(["","","","true","","guide"],2,1)
	assert(keys(a)==["true","guide"] and a.merges.is_empty() and a.points==0)
	a=simulate(["","true","","","","guide"],2,1)
	assert(keys(a)==["true","guide"] and a.merges.is_empty() and a.points==0)
	a=simulate(["","true","","","","guide"],2,2)
	assert(keys(a)==["true"] and a.merges.is_empty() and a.points==1 and a.refund==1)
	a=simulate(["","round","true","guide","","guide"])
	assert(keys(a)==["round"] and a.merges.is_empty() and a.points==1 and a.errors[0].slot==2)
	print("PASS no phantom credits on empty, failed and bypassed paths, refund limited to net spend")

func loops():
	var slots=["while","ready","guide","",""]
	var loop=simulate(slots,2,0,50,{1:"round"})
	assert(keys(loop)==["round","round","guide"] and loop.points==2 and loop.merges.is_empty())
	assert(loop.side_paths==[side(1,2,0)])
	loop=simulate(slots,0)
	assert(keys(loop)==["guide"] and loop.side_paths.is_empty())
	loop=simulate(["round","while","ready","round",""],2,0,50,{2:"round"})
	assert(keys(loop)==["round","round","round","round"] and loop.points==0 and loop.merges.is_empty())
	assert(loop.errors.is_empty() and loop.side_paths==[side(2,1,0)])
	loop=simulate(["true","while","ready","guide",""],2,0,50,{2:"round"})
	assert(keys(loop)==["true","guide"] and loop.points==0 and loop.side_paths.is_empty())
	loop=simulate(["round","while","ready","guide",""],2,0,50,{2:"guide"})
	assert(keys(loop)==["round","guide"] and loop.points==1 and loop.merges.is_empty())
	assert(loop.errors[0].code=="cycle" and loop.errors[0].slot==1 and loop.side_paths==[side(2,1,2)])
	# A failure after two successful iterations cannot debit or refund the
	# caller. A bypass lets the main lane pay for its own expensive shot.
	for charm in [0,1,2]:
		loop=simulate(["while","wounded","true","",""],2,charm,40,{1:"round"})
		assert(loop.errors[0].code=="points" and loop.errors[0].bypassed==(charm==1))
		assert(loop.side_paths==[side(1,2,0)] and loop.merges.is_empty() and loop.refund==0)
		assert(keys(loop)==(["round","round","true"] if charm==1 else ["round","round"]))
		assert(loop.points==(0 if charm==1 else 2))
	loop=simulate(["round","while","wounded","guide",""],2,2,40,{2:"round"})
	assert(loop.side_paths==[side(2,1,0)] and loop.points==2 and loop.refund==1)
	loop=simulate(["thrice","thrice","ready","",""],2,2,50,{2:"true"})
	assert(loop.effects.size()==Program.MAX_EFFECTS and loop.errors[0].code=="limit")
	assert(loop.side_paths.size()==9 and loop.side_paths.back()==side(2,2,2))
	assert(loop.points==2 and loop.refund==0 and loop.merges.is_empty())
	var a=simulate(["while","ready","round","",""],2,1,50,{1:"guide"})
	assert(keys(a)==["guide"] and a.errors[0].code=="cycle" and not a.errors[0].bypassed)
	a=simulate(["while","info","guide","",""])
	assert(a.errors[0].code=="condition" and a.points==2)
	a=simulate(["thrice","thrice","guide","",""])
	assert(a.effects.size()==Program.MAX_EFFECTS and a.errors[0].code=="limit")
	a=simulate(["thrice","thrice","thrice","thrice","low"])
	assert(a.steps==Program.MAX_STEPS+1 and a.errors[0].code=="limit")
	slots=["thrice","round","guide","",""]
	a=simulate(slots)
	assert(keys(a)==["round","round"] and a.points==0)
	a=simulate(slots,2,1)
	assert(a.errors[0].bypassed and keys(a)==["round","round","guide"] and a.points==0)
	a=simulate(["info","round","guide","",""],0,1)
	assert(a.errors.size()==2 and not a.errors[1].bypassed and a.effects.is_empty())
	a=simulate(slots,2,2)
	assert(a.refund==1 and a.points==1 and keys(a)==["round","round"])
	a=simulate(slots,0,2)
	assert(a.refund==0 and a.points==0)
	print("PASS while rechecks, malformed conditions, no progress, both hard limits, stop, bypass and bounded refund")

func authority():
	var r=Rules.new()
	r.register_actor(1)
	r.register_actor(2)
	assert(r.deploy(1,0,1,true))
	var draft=Program.defaults()
	var checks={"kits":draft,"editing":true,"charm":0}
	assert(not r.submit(1,1,"equip",2).ok)
	draft.switch.slots[0]="round"
	assert(not r.submit(1,2,"equip",2,checks).ok)
	draft.switch=Program.example("switch",1)
	draft.hammer.sockets[0]="swing"
	assert(not r.submit(1,3,"equip",2,checks).ok)
	draft.hammer=Program.example("hammer",1)
	assert(r.submit(1,4,"equip",2,checks).ok)
	draft.switch.slots[1]="guide"
	assert(not r.submit(1,4,"basic").ok)
	var action=r.submit(1,5,"basic")
	assert(keys(action.program)==["true","guide"] and action.points==0)
	assert(action.program.start_points==2 and action.program.merges==[merge(0,2,0)])
	assert(is_equal_approx(r.snapshot(1).cd.basic,0.82))
	assert(r.snapshot(2).kits==Program.defaults() and r.snapshot(2).points==2)
	assert(bytes_to_var(var_to_bytes(action))==action)
	draft.switch=Program.example("switch",3)
	assert(r.submit(1,6,"equip",2,checks).ok)
	assert(r.hurt_actor(1,"drain",10,2).drained==0)
	r.advance(1)
	assert(r.submit(1,7,"basic").program.errors[0].code=="points")
	assert(r.snapshot(1).faulted["switch"] and r.snapshot(2).faulted.is_empty())
	r.advance(1)
	assert(keys(r.submit(1,8,"basic").program)==["guide"])
	assert(r.snapshot(1).faulted["switch"])
	r.advance(5)
	assert(keys(r.submit(1,9,"basic").program)==["guide","info"])
	assert(not r.snapshot(1).faulted["switch"])
	for kind in 3:
		var foe={"hp":300,"kind":kind,"combat_id":"dummy"}
		var physical=r.damage(1,foe,30,"gun","physical","round")
		var magic=r.damage(1,foe,40,"gun","magic","info")
		var pure=r.damage(1,foe,40,"gun","true","true")
		assert(physical.amount==[30,30,20][kind] and magic.amount==[40,10,40][kind])
		assert(pure.amount==40 and pure.resist==0 and pure.school=="true")
		if kind==1: assert(r.damage(1,foe,20,"pulse").amount==10)
	print("PASS validated per-actor equipment, replay, independent drafts, cooldown, damage schools and resistance")

func editor():
	var arm=g.armory
	press(KEY_T)
	var before=g.battle.state()
	press(KEY_K)
	var time=g.t
	g._process(2.0)
	assert(g.pause=="cards" and g.t==time and arm.index==1)
	click(arm.tab_rect(0))
	assert(not arm.enhanced and arm.direct_damage(0)==10)
	press(KEY_X)
	assert(arm.enhanced and arm.direct_damage(0)==20 and g.strikes==before.cells)
	click(arm.AMPLIFY)
	assert(not arm.enhanced and arm.direct_damage(0)==10)
	click(arm.options.wounded)
	click(arm.slot_rect(0,true))
	click(arm.options.long)
	assert(arm.selected()=="")
	click(arm.options.chime)
	press(KEY_RIGHT)
	click(arm.options.swing)
	assert(arm.kit()==Program.example("hammer",1))
	press(KEY_H)
	assert(keys(arm.preview)==["chime","swing"] and g.hp==50)
	press(KEY_ESCAPE)
	assert(g.pause=="" and g.battle.state()==before)
	press(KEY_K)
	press(KEY_3)
	click(arm.options.round)
	assert(arm.selected()=="ready")
	press(KEY_P)
	assert(keys(arm.preview)==["true","guide"])
	click(arm.POINTS)
	assert(keys(arm.preview)==["guide"] and g.battle.local_actor.points==2)
	press(KEY_V)
	click(arm.SAVE)
	assert(g.pause=="" and g.battle.state().gun_frame=="switch" and g.battle.state().charm==1 and g.battle.state().points==2)
	press(KEY_1)
	press(KEY_2)
	g.enter(0,0,-1)
	press(KEY_K)
	assert(arm.index==2 and arm.example_index()==1)
	press(KEY_2)
	press(KEY_DELETE)
	assert(arm.preview.errors[0].code=="null")
	press(KEY_DOWN)
	press(KEY_SPACE)
	assert(arm.selected()=="guide")
	press(KEY_ESCAPE)
	print("PASS paused mouse and keyboard editing, cancel, socket filters, commit, frame recall and room persistence")

func drag_and_drop():
	var arm=g.armory
	press(KEY_K)
	assert(arm.ATLAS.get_size()==Vector2(320,256))
	assert(arm.ICON_ORDER.size()==Program.CARDS.size())
	for key in Program.CARDS: assert(arm.ICON_ORDER.count(key)==1)
	press(KEY_3)
	drag_card(arm.options.ready,arm.slot_rect(0))
	assert(arm.selected()=="ready")
	var saved=arm.kit().duplicate(true)
	drag_card(arm.options.info,arm.slot_rect(0))
	assert(arm.kit()==saved)
	drag_card(arm.slot_rect(0),arm.slot_rect(1))
	assert(arm.kit()==saved)
	drag_card(arm.options.wounded,arm.slot_rect(1))
	drag_card(arm.options.round,arm.slot_rect(1,true))
	drag_card(arm.options.splash,arm.slot_rect(1,true))
	assert(arm.kit().sockets[1]=="round")
	drag_card(arm.slot_rect(1),arm.slot_rect(3))
	assert(arm.kit().slots[1]=="guide" and arm.kit().slots[3]=="wounded")
	assert(arm.kit().sockets=={3:"round"})
	drag_card(arm.options.guide,arm.slot_rect(5))
	drag_card(arm.slot_rect(3,true),arm.slot_rect(5))
	assert(arm.kit().sockets[3]=="guide" and arm.kit().slots[5]=="round")
	drag_card(arm.slot_rect(5),arm.LIBRARY)
	assert(arm.kit().slots[5]=="")
	drag_card(arm.slot_rect(3),arm.slot_rect(0),false)
	press(KEY_ESCAPE)
	mouse_button(arm.slot_rect(0).get_center(),false)
	assert(not arm.dragging() and g.pause=="cards" and arm.kit().sockets[3]=="guide")
	mouse_button(arm.slot_rect(3).get_center(),true,MOUSE_BUTTON_RIGHT)
	assert(arm.kit().sockets.is_empty() and arm.kit().slots[3]=="")
	press(KEY_ESCAPE)
	assert(g.battle.local_actor.kits.switch==Program.example("switch",1))
	print("PASS all 20 icons, drag to equip, legal swaps, socket transfer, invalid drops, removal and cancel")

func load_kit(index:int, slots:Array, charm:=0, sockets:={}):
	g.clear_mobs()
	g.battle.advance(1.5)
	g.battle.local_actor.points=2
	g.player.position=Vector3(0,0,3.2)
	g.yaw=0
	g.update_camera(1)
	press(KEY_K)
	var arm=g.armory
	arm.select_frame(index)
	arm.actor.kits[arm.frame()]={"slots":slots,"sockets":sockets}
	arm.actor.charm=charm
	arm.refresh()
	press(KEY_ENTER)
	assert(g.pause=="")
	g.aim_cursor=g.art.camera.unproject_position(g.player.position+Vector3(7,g.Battlefield.SHOT_HEIGHT,0))

func wounded_guide():
	g.hp=40
	load_kit(1,["guide","wounded","","",""],0,{1:"true"})
	var p=g.battle.local_actor
	assert(p.weapon=="gun" and p.gun_frame=="gun" and p.charm==0)
	assert(p.hp==40 and p.max_hp==50 and p.points==2 and p.capacity==2)
	# Standard module, no hit recharge. Fire twice on the same loadout and
	# same target, advancing only the attack cooldown between triggers.
	assert(p.module==0 and p.elapsed==0)
	var cycles=p.cycles
	var target=dummy(5.0)
	target.hp=200
	var casts=[]
	var record=func(event):
		if event.has("program"):casts.append(event.program)
	g.battle.rules.resolved.connect(record)
	for i in 2:
		assert(g.battle.input("basic"))
		var shots=g.battle.bullets
		assert(shots.size()==2 and shots[0].effect.key=="guide" and shots[1].effect.key=="true")
		assert(shots[0].delay==0 and shots[1].delay==Program.SHOT_GAP)
		var cast=casts[i]
		assert(cast.start_points==2 and cast.points==2 and p.points==2)
		assert(cast.side_paths==[side(1,2,0)] and cast.merges.is_empty() and cast.errors.is_empty())
		g.battle.fly(0.4)
		assert(target.hp==200-50*(i+1) and shots.is_empty() and p.points==2)
		g.fight(g.hit_stop,Vector3.ZERO)
		g.battle.advance(p.cd.basic)
		assert(p.points==2 and p.cycles==cycles and p.elapsed==0)
	g.hp=50
	assert(g.battle.input("basic") and g.battle.bullets.size()==1)
	assert(keys(casts[2])==["guide"] and casts[2].side_paths.is_empty() and casts[2].errors.is_empty())
	g.battle.fly(0.4)
	assert(target.hp==90 and p.points==2)
	g.fight(g.hit_stop,Vector3.ZERO)
	g.battle.advance(p.cd.basic)
	g.hp=40
	p.points=1
	assert(g.battle.input("basic") and g.battle.bullets.size()==1)
	assert(keys(casts[3])==["guide"] and casts[3].side_paths==[side(1,1,1)])
	assert(casts[3].errors[0].code=="points" and casts[3].errors[0].child and p.points==1)
	g.battle.fly(0.4)
	assert(target.hp==80 and p.points==1 and p.cycles==cycles)
	g.battle.rules.resolved.disconnect(record)
	g.hp=g.max_hp

func live_fire():
	wounded_guide()
	# Even at 10 remaining HP a guide hit does only its own damage.
	for life in [39,40,41]:
		load_kit(1,["guide","","","",""])
		g.strikes=1
		g.add_enemy(g.player.position+Vector3.RIGHT*5,2,0)
		var foe=g.enemies[0]
		foe.hp=life
		assert(not g.battle.input("amplify") and not g.winding and g.battle.bullets.is_empty())
		assert(g.battle.input("basic"))
		g.battle.fly(0.3)
		assert(foe.hp==life-30 and g.strikes==1)
	load_kit(1,["splash","info","","",""])
	g.add_enemy(g.player.position+Vector3.RIGHT*5,2,0)
	g.add_enemy(g.player.position+Vector3(5,0,-1.6),1,1)
	g.add_enemy(g.player.position+Vector3(5,0,1.6),1,2)
	var primary=g.enemies[0]
	var side=g.enemies[1]
	var covered=g.enemies[2]
	# Walls use a center and half-extents including the actor clearance.
	g.plan.walls.append(Rect2(5,4.0,1.4,0.56))
	assert(g.battle.input("basic"))
	g.battle.fly(0.3)
	g.plan.walls.pop_back()
	assert(primary.hp==0 and side.hp==10 and covered.hp==20 and g.battle.state().points==1)
	assert(g.battle.waves.back().style=="splash")
	load_kit(1,["twice","fan","round","",""])
	g.battle.local_actor.module=4
	g.add_enemy(g.player.position+Vector3.RIGHT*5,2,0)
	var target=g.enemies[0]
	assert(g.battle.input("basic") and g.battle.state().points==0)
	assert(g.battle.bullets.size()==6)
	var bullets=g.battle.bullets
	assert(bullets[0].dir.dot(bullets[1].dir)<0.99 and bullets[3].delay>0)
	g.battle.fly(0.3)
	assert(target.hp==20 and g.battle.state().points==1)
	g.battle.local_actor.module=0
	load_kit(1,["thrice","round","guide","",""])
	g.add_enemy(g.player.position+Vector3.RIGHT*5,2,0)
	assert(g.battle.input("basic") and "技力不足" in g.battle.error_text)
	assert(g.battle.bullets.size()==2 and g.battle.state().points==0)
	g.battle.fly(0.4)
	assert(g.enemies.is_empty())
	load_kit(1,["while","ready","round","",""],0,{1:"guide"})
	assert(g.battle.input("basic") and "死循环" in g.battle.error_text and g.battle.bullets.size()==1)
	load_kit(2,["ready","true","","guide","",""])
	assert(g.battle.input("basic") and g.battle.bullets[0].effect.school=="true")
	assert(g.battle.state().points==0 and g.battle.bullets.size()==2)
	var preset=Program.example("switch",4)
	for last in ["guide","info"]:
		preset.slots[5]=last
		load_kit(2,preset.slots)
		var target_at_join=dummy(5.0)
		assert(g.battle.input("basic") and g.battle.state().points==0)
		assert(g.battle.bullets.size()==(3 if last=="guide" else 2))
		if last=="info":assert("技力不足" in g.battle.error_text)
		g.battle.fly(0.6)
		assert(target_at_join.hp==(20 if last=="guide" else 30))
	print("PASS 80 damage with free guide at slot 6, 70 and insufficient SP with info")
	g.enter(0,0,-1)
	assert(g.battle.bullets.is_empty())
	print("PASS live gun sweep, splash blocked by walls, spread directions, one recharge per burst, delayed hits and faults")

func melee():
	load_kit(0,["twice","long","smash"])
	g.add_enemy(g.player.position+Vector3.RIGHT*3.5,2,0)
	g.strikes=0
	assert(not g.battle.input("amplify") and not g.winding and g.battle.state().cd.basic==0)
	g.strikes=2
	press(KEY_X)
	assert(g.winding and g.battle.state().cells==2)
	assert(not g.battle.input("basic"))
	g.try_dash()
	assert(not g.winding and g.battle.state().points==2 and g.strikes==2)
	g.dash=0
	g.battle.advance(0.6)
	assert(g.battle.input("amplify"))
	for i in 3: g.fight(0.065,Vector3.ZERO)
	assert(g.battle.state().points==0 and g.strikes==1 and g.enemies.is_empty())
	assert(g.battle.swing_reach==4.5)
	print("PASS cancel before contact, extended melee, two paid hits, single cell and one defeat")

func dummy(distance:=2.0):
	g.add_enemy(g.player.position+Vector3.RIGHT*distance,0,g.enemies.size())
	var target=g.enemies.back()
	target.hp=100
	return target

func contact(op:String):
	var before=g.strikes
	var points=g.battle.local_actor.points
	assert(g.battle.input(op))
	g.fight(g.CONTACT-0.01,Vector3.ZERO)
	assert(g.winding and g.strikes==before and g.battle.local_actor.points==points)
	g.fight(0.02,Vector3.ZERO)
	assert(not g.winding)

func live_cells():
	g.strikes=3
	load_kit(0,["smash","swing",""])
	var a=dummy()
	var b=dummy(-2.0)
	contact("amplify")
	assert(a.hp==40 and b.hp==40 and g.strikes==2)
	load_kit(0,["twice","smash",""])
	a=dummy()
	contact("amplify")
	assert(a.hp==30 and g.strikes==1)
	load_kit(0,["wounded","swing",""],0,{0:"chime"})
	g.hp=g.max_hp
	a=dummy()
	contact("amplify")
	assert(a.hp==90 and g.strikes==1)
	load_kit(0,["smash","swing",""],1)
	g.battle.local_actor.points=0
	a=dummy()
	contact("amplify")
	assert(a.hp==90 and g.strikes==1)
	load_kit(0,["swing","long","smash"])
	a=dummy(3.5)
	contact("amplify")
	assert(a.hp==70 and g.strikes==1)
	load_kit(0,["chime","",""])
	contact("amplify")
	assert(g.strikes==1)
	load_kit(0,["chime","",""])
	a=dummy()
	contact("amplify")
	assert(a.hp==60 and g.strikes==0)
	load_kit(0,["chime","",""])
	contact("basic")
	assert(g.strikes==0)
	load_kit(0,["twice","chime",""])
	a=dummy()
	b=dummy(-2.0)
	contact("basic")
	assert(a.hp==40 and b.hp==40 and g.strikes==1)
	load_kit(0,["swing","chime",""])
	g.strikes=99
	a=dummy()
	contact("basic")
	assert(a.hp==60 and g.strikes==100)
	# X latches intent and starting SP. Health and targets are read at contact.
	load_kit(0,["wounded","swing",""],0,{0:"chime"})
	assert(g.hp==g.max_hp and g.battle.input("amplify"))
	g.fight(g.CONTACT-0.01,Vector3.ZERO)
	g.hp-=1
	a=dummy()
	g.fight(0.02,Vector3.ZERO)
	assert(a.hp==50 and g.strikes==99 and g.battle.local_actor.points==2)
	g.hp=g.max_hp
	print("PASS contact-only cost, group hits, skips, bypasses, missed first strike and once-per-swing chime")

func screenshots(folder:String):
	press(KEY_T)
	press(KEY_K)
	for page in ["fork","drag","socket","error","cycle"]:
		match page:
			"fork": press(KEY_3)
			"drag": drag_card(g.armory.options.fan,g.armory.slot_rect(1),false)
			"socket":
				press(KEY_ESCAPE)
				mouse_button(g.armory.slot_rect(1).get_center(),false)
				press(KEY_1)
				press(KEY_P)
				press(KEY_RIGHT)
				press(KEY_H)
			"error":
				for i in 4: press(KEY_H)
				press(KEY_2)
				for i in 3: press(KEY_P)
			"cycle":
				press(KEY_P)
				press(KEY_ENTER)
				g.battle.input("basic")
		g.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		var path=folder.path_join(page+".png")
		var result=root.get_texture().get_image().save_png(path)
		assert(result==OK)
		print("Saved ",path)

func run():
	logic()
	amplifier()
	route_balances()
	branches()
	switch_merges()
	interrupted_routes()
	loops()
	authority()
	g=NIGHT.instantiate()
	root.add_child(g)
	g.set_process(false)
	g.setup_run(41,true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			await screenshots(arg.trim_prefix("--shots="))
			g.free()
			quit()
			return
	editor()
	drag_and_drop()
	live_fire()
	melee()
	live_cells()
	g.free()
	quit()
