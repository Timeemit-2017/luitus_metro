extends "res://ui/armory.gd"
## Reuse the slot editor, but keep the guide's draft and measurements private.
const Metrics=preload("res://combat/weapon_metrics.gd")
const Bestiary=Rules.Bestiary
const TARGET=Rect2(278,29,250,50)
const GROUP=Rect2(540,29,166,50)
const MODULE=Rect2(56,729,183,60)
const ACCESSORY=Rect2(251,729,224,60)
const PIN=Rect2(487,729,212,60)
const DISMISS=Rect2(1044,111,176,48)
const FIELDS=["damage","dps","efficiency","sustained"]
const HEADINGS=["首轮伤害","首轮 DPS","伤害 / 技力","30 秒持续 DPS"]
enum { EDIT, TARGETS, REPORT }
var active:=false
var overlay:=EDIT
var targets=[""]+Bestiary.BOOK.keys()
var target:=""
var focus:=0
var group:=false
var metrics:Dictionary
var pinned:Dictionary
var baseline:Dictionary

func setup(source:Dictionary,draft_index:int):
	var rules=Rules.new()
	rules.register_actor(1)
	var weapon=0
	if not source.is_empty():
		rules.submit(1,1,"module",source.module,{"at_bench":true})
		weapon=0 if source.weapon=="hammer" else Program.WEAPONS.find(source.gun_frame)
	actor=rules.snapshot(1)
	actor.training=true
	actor.points=actor.capacity
	actor.kits=Program.defaults(true) if source.is_empty() else source.kits.duplicate(true)
	actor.charm=0 if source.is_empty() else source.charm
	trial=actor.duplicate()
	select_frame(draft_index if draft_index>=0 else weapon)

func refresh():
	super.refresh()
	metrics=Metrics.measure(frame(),kit(),trial,actor.charm,enhanced,target,group)
	# Changing targets or starting resources re-tests both builds on equal terms.
	if not pinned.is_empty():
		baseline=Metrics.measure(pinned.frame,pinned.kit,trial,pinned.charm,pinned.enhanced,target,group)

func toggle_pin():
	if pinned.is_empty():
		pinned={"frame":frame(),"kit":kit().duplicate(true),"charm":actor.charm,"enhanced":enhanced}
		baseline=metrics
	else:
		pinned={}
		baseline={}

func cycle_module():
	var rules=Rules.new()
	rules.register_actor(1)
	rules.submit(1,1,"module",(trial.module+1)%Rules.MODULES.size(),{"at_bench":true})
	var config=rules.snapshot(1)
	for key in ["module","capacity","interval"]:
		actor[key]=config[key]
		trial[key]=config[key]
	actor.points=actor.capacity
	trial.points=actor.capacity
	refresh()

func charm_rect() -> Rect2:
	return ACCESSORY

func close(_g,save:bool):
	if save:overlay=REPORT
	else:active=false

func target_rect(i:int) -> Rect2:
	return Rect2(220+338*(i%3),211+74*floori(i/3.0),324,64)

func choose(i:int):
	target=targets[i]
	overlay=EDIT
	refresh()

func handle(g,e):
	var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else KEY_NONE
	if e is InputEventMouse:pointer=e.position*SIZE/g.hud.size.max(Vector2.ONE)
	var click=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
	if overlay!=EDIT:
		if key==KEY_ESCAPE or (click and DISMISS.has_point(pointer)):
			overlay=EDIT
		elif overlay==REPORT:
			if key in [KEY_ENTER,KEY_KP_ENTER]:overlay=EDIT
		elif click:
			for i in targets.size():
				if target_rect(i).has_point(pointer):
					choose(i)
					return
		else:
			match key:
				KEY_ENTER,KEY_KP_ENTER:choose(focus)
				KEY_RIGHT,KEY_TAB:focus=posmod(focus+1,targets.size())
				KEY_LEFT:focus=posmod(focus-1,targets.size())
				KEY_UP:focus=posmod(focus-3,targets.size())
				KEY_DOWN:focus=posmod(focus+3,targets.size())
		return
	if drag.is_empty():
		if key==KEY_T or (click and TARGET.has_point(pointer)):
			focus=targets.find(target)
			overlay=TARGETS
			return
		if key==KEY_G or (click and GROUP.has_point(pointer)):
			group=not group
			refresh()
			return
		if key==KEY_M or (click and MODULE.has_point(pointer)):
			cycle_module()
			return
		if key==KEY_B or (click and PIN.has_point(pointer)):
			toggle_pin()
			return
	super.handle(g,e)

func target_name(id:String) -> String:
	return "训练木桩" if id=="" else Bestiary.BOOK[id].name

func draw(view):
	ui=view
	ui.rect(0,0,1440,810,DARK)
	ui.rect(56,0,155,5,ui.AQUA)
	ui.rect(211,0,46,5,ui.GOLD)
	ui.label("武器装配台",54,67,36,ui.INK,true)
	button(TARGET,"T   目标   /   "+target_name(target),ui.AQUA)
	button(GROUP,"G    "+("三目标" if group else "单体"),ui.AQUA,group)
	button(LIFE,"H   生命   %d / %d"%[trial.hp,trial.max_hp],ui.INK)
	button(POINTS,"J   技力   %d / %d"%[trial.points,trial.capacity],ui.ICE)
	button(BACK,"Esc   返回图鉴",ui.DIM)
	draw_weapons()
	draw_board()
	draw_palette()
	draw_metrics()
	draw_controls()
	draw_drag()
	if overlay!=EDIT:draw_overlay()
	ui=null

func value(data:Dictionary,key:String) -> String:
	if key=="efficiency" and data.cost==0:return "—"
	return str(data[key]) if key=="damage" else "%.1f"%data[key]

func draw_metrics():
	ui.rect(56,540,840,160,PANEL)
	var colors=[ui.INK,ui.ICE,ui.GOLD,ui.AQUA]
	for i in FIELDS.size():
		var x=76+i*210
		var key=FIELDS[i]
		if i>0:ui.rect(x-20,558,1,66,EDGE)
		ui.label(HEADINGS[i],x,570,17,ui.DIM,true)
		var display=value(metrics,key)
		ui.label(display,x,614,30 if display.length()>5 else 34,colors[i],true)
		if not baseline.is_empty():
			var delta=metrics[key]-baseline[key]
			var diff="%+d"%delta if key=="damage" else "%+.1f"%delta
			if display=="—" or value(baseline,key)=="—":diff="—"
			var ink=ui.DIM if diff=="—" or is_zero_approx(delta) else (ui.AQUA if delta>0 else ui.RED)
			ui.label(diff,x+109,611,16,ink,true)
	ui.rect(76,632,800,1,EDGE)
	ui.label("首轮   %d 段     %.2f 秒     净耗 %d 技力"%[preview.effects.size(),metrics.interval,metrics.cost],76,659,17,ui.INK)
	ui.label("30 秒   %d 伤害     %d 次攻击     %d 次报错"%[metrics.total,metrics.attacks,metrics.faults],463,659,17,ui.INK)
	if not preview.errors.is_empty():
		ui.label(preview.errors.back().text+("    已退 1 点技力" if preview.refund else ""),76,686,16,ui.RED,true)
	elif metrics.cost==0:
		ui.label("首轮净消耗为 0，不计算每点技力伤害",76,686,16,ui.DIM)
	else:
		ui.label("每点技力伤害按首轮净消耗计算",76,686,16,ui.DIM)
	var note="仅模拟，装配和资源不会带入夜班"
	if not pinned.is_empty():
		note="差值对照    "+Program.FRAMES[pinned.frame].name+(" · 强化" if pinned.enhanced else "")+"   /   "+Program.CHARMS[pinned.charm]
	ui.label(note,463,686,16,ui.AQUA if not pinned.is_empty() else ui.DIM)

func draw_controls():
	ui.rect(56,716,1328,1,EDGE)
	button(MODULE,"M   回路   "+Rules.MODULES[trial.module],ui.ICE)
	button(ACCESSORY,"V   饰品   "+Program.CHARMS[actor.charm],ui.GOLD)
	button(PIN,"B    "+("取消对照" if not pinned.is_empty() else "固定对照"),ui.AQUA,not pinned.is_empty())
	button(SAVE,"Enter    测试报告",ui.GOLD,true,22)
	var hint="拖动装入或换位       右键卸下"
	if dragging():hint="松开放置    拖回卡库卸下    Esc 取消"
	elif pointer.x<0:hint="← → 选槽   ↑ ↓ 选卡   空格装入"
	elif PIN.has_point(pointer):hint="固定武器、卡牌、强化状态和饰品"
	elif GROUP.has_point(pointer):hint="切换单体与三目标合计伤害"
	elif TARGET.has_point(pointer):hint="选择木桩或怪物，按常态抗性测算"
	elif MODULE.has_point(pointer):hint="更换回路时，初始技力会补满"
	ui.mid(hint,905,765,17,ui.DIM)
	if ACCESSORY.has_point(pointer) or MODULE.has_point(pointer):
		ui.rect(56,666,840,34,TILE)
		ui.label(Program.CHARM_TIPS[actor.charm] if ACCESSORY.has_point(pointer) else Rules.INFO[trial.module],76,690,17,ui.INK,true)

func draw_overlay():
	ui.rect(0,0,1440,810,Color("020810dc"))
	ui.rect(184,84,1072,642,PANEL)
	ui.rect(184,84,1072,4,ui.AQUA)
	button(DISMISS,"Esc   返回装配",ui.INK)
	if overlay==TARGETS:
		ui.label("选择测试目标",220,148,30,ui.INK,true)
		ui.label("所有目标静止且生命无限，使用常态抗性和固定减伤。",220,184,18,ui.DIM)
		for i in targets.size():
			var id=targets[i]
			var spec=Bestiary.BOOK.get(id,Metrics.DUMMY)
			var tile=target_rect(i)
			var x=tile.position.x
			var y=tile.position.y
			var tint=ui.AQUA if id=="" else ui.MONSTER_COLORS[spec.kind]
			ui.draw_rect(tile,EDGE if tile.has_point(pointer) else TILE)
			ui.rect(x,y,4,64,tint)
			if i==focus:ui.draw_rect(tile,ui.GOLD,false,2)
			ui.label(target_name(id),x+16,y+27,20,tint,true)
			ui.label("无抗性" if id=="" else Bestiary.TYPES[spec.kind],x+227,y+26,16,ui.DIM)
			ui.label("物抗 %d%%     法抗 %d%%     减伤 %d"%[spec.physical,spec.magic,spec.armor],x+16,y+52,16,ui.INK)
		ui.label("点击目标或用方向键选择，按 Enter 确认",220,691,17,ui.GOLD)
	else:draw_report()

func draw_report():
	ui.label("测试报告",220,148,30,ui.INK,true)
	ui.label(Program.FRAMES[frame()].name+"     /     "+target_name(target)+(" × 3" if group else " × 1"),409,145,21,ui.AQUA,true)
	var summary=[
		["首轮伤害",str(metrics.damage),"首轮 DPS",value(metrics,"dps"),"伤害 / 技力",value(metrics,"efficiency"),"首轮间隔","%.2f 秒"%metrics.interval],
		["30 秒总伤害",str(metrics.total),"持续 DPS",value(metrics,"sustained"),"净耗技力",str(metrics.spent),"攻击 / 报错","%d / %d"%[metrics.attacks,metrics.faults]]]
	for row in summary.size():
		for col in 4:
			var x=220+252*col
			var y=181+93*row
			ui.rect(x,y,242,84,TILE)
			ui.label(summary[row][col*2],x+18,y+29,17,ui.DIM)
			ui.label(summary[row][col*2+1],x+18,y+66,27,ui.AQUA if col==1 else ui.INK,true)
	var end="30 秒后剩余   %d 技力"%metrics.points
	if frame()=="hammer":end+="     %d 枚电芯"%metrics.cells
	if metrics.spent>0:end+="             全程每点技力伤害   %.1f"%(float(metrics.total)/metrics.spent)
	ui.label(end,220,393,19,ui.GOLD,true)
	ui.rect(220,414,1000,1,EDGE)
	var hits="单体每段只算一次直击，不计侧弹和溅射。"
	if group:hits="三目标紧靠，锤击全中，群攻每发各中一只，溅射波及其余两只。"
	var notes=[
		"DPS 表示每秒伤害。首轮 DPS = 首轮伤害 ÷ 含多段延时的间隔。持续 DPS = 30 秒总伤害 ÷ 30。",
		"伤害 / 技力 = 首轮伤害 ÷ 首轮净耗。净耗为起手技力减去主路结算和退款后的余额。净耗为 0 时显示横线。",
		"条件子槽单独用起手技力，不改变所在路余额。道岔枪上下路在第 6 槽前取最低余额。命中回点另算。",
		"冷却结束立即攻击，计入 30 秒内发起的整轮伤害。忽略前摇、命中停顿、弹道时间、藏品和角色被动。",
		hits,
		Rules.MODULES[trial.module]+"回路    "+Rules.INFO[trial.module],
		Program.CHARMS[actor.charm]+"    "+Program.CHARM_TIPS[actor.charm]]
	if frame()=="hammer":notes.append("有电芯时优先强化，耗尽后改为普通锤击，普通谐振命中可补充电芯。" if enhanced else "普通锤击不消耗电芯。谐振命中时每锤补充 1 枚电芯。")
	for i in notes.size():ui.label(notes[i],220,450+34*i,18,ui.INK if i<5 else ui.AQUA)
