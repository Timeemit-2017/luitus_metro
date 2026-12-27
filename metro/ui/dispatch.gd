extends RefCounted
## Menu coordinates use the same 1440 x 810 canvas as the gameplay HUD.
## Browsing never updates the actor. The host commits a choice on departure.
const Crew = preload("res://crew.gd")
const PAPER = Color("f9f2df")
const QUIET = Color("aec1c6")
const AMBER = Color("ffb74f")
const DARK = Color("081018")
const RULE = Color("627c8b80")
const MINT = Color("85dfc6")
const NAV = ["开始夜班","战斗试玩","操作说明","夜班图鉴","退出游戏"]
const BAR = Rect2(990,578,376,70)
const BACK = Rect2(58,727,215,60)
const ABANDON = Rect2(731,447,216,57)
const CANCEL = Rect2(491,447,216,57)
const MAP_MENU = Rect2(1000,724,150,35)
const MAP_GUIDE = Rect2(1190,724,168,35)
const MAP_BACK = Rect2(1180,72,188,45)
const RESULTS_BACK = Rect2(541,569,358,60)
const BASE_SIZE = Vector2(1440,810)
var member := 0
var weapon := 0
var cursor := 0
var pointer := Vector2(-1,-1)
var ui

func nav_rect(i:int) -> Rect2:
	return Rect2(103,343+i*70,402,61)

func member_rect(i:int) -> Rect2:
	return Rect2(72,225+i*122,375,105)

func weapon_rect(i:int) -> Rect2:
	return Rect2(990+193*i,441,183,62)

func activate(g,index):
	match index:
		0:g.prepare_night()
		1:g.deploy(true)
		2:g.pause="help"
		3:g.guide.open(g)
		4:g.get_tree().quit()

func select(g,who:int,arm:int):
	member=posmod(who,Crew.ROLES.size())
	weapon=posmod(arm,Crew.WEAPONS.size())
	g.preview_member()

func handle(g,e):
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		pointer=e.position*BASE_SIZE/g.hud.size.max(Vector2.ONE)
		var click=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
		if g.pause=="intro":
			for i in NAV.size():
				if nav_rect(i).has_point(pointer):
					cursor=i
					if click:activate(g,i)
					return
		elif click:
			if g.pause=="map":
				if MAP_MENU.has_point(pointer):g.pause="abandon"
				elif MAP_GUIDE.has_point(pointer):g.guide.open(g)
				elif MAP_BACK.has_point(pointer):g.close_map()
			elif g.pause in ["win","lose"]:
				if RESULTS_BACK.has_point(pointer):g.get_tree().reload_current_scene()
			elif g.pause=="abandon":
				if ABANDON.has_point(pointer):g.get_tree().reload_current_scene()
				if CANCEL.has_point(pointer):g.pause="map"
			elif BACK.has_point(pointer):
				if g.pause=="help":g.pause="intro"
				else:g.show_intro()
			elif g.pause=="prep":
				for i in Crew.ROLES.size():
					if member_rect(i).has_point(pointer):select(g,i,weapon)
				for i in Crew.WEAPONS.size():
					if weapon_rect(i).has_point(pointer):select(g,member,i)
				if BAR.has_point(pointer):g.deploy()
		return
	if not (e is InputEventKey and e.pressed and not e.echo):return
	pointer=Vector2(-1,-1)
	var k=e.keycode
	var accept=k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]
	match g.pause:
		"intro":
			if k in [KEY_UP,KEY_W]:cursor=posmod(cursor-1,NAV.size())
			elif k in [KEY_DOWN,KEY_S]:cursor=(cursor+1)%NAV.size()
			elif k==KEY_T:activate(g,1)
			elif k==KEY_N:g.guide.open(g)
			elif accept:activate(g,cursor)
		"help":
			if k==KEY_ESCAPE or accept:g.pause="intro"
		"abandon":
			if k==KEY_ESCAPE:g.pause="map"
			elif k in [KEY_ENTER,KEY_KP_ENTER]:g.get_tree().reload_current_scene()
		"prep":
			if k==KEY_ESCAPE:g.show_intro()
			elif k in [KEY_UP,KEY_W]:select(g,member-1,weapon)
			elif k in [KEY_DOWN,KEY_S]:select(g,member+1,weapon)
			elif k>=KEY_1 and k<=KEY_3:select(g,k-KEY_1,weapon)
			elif k in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D,KEY_TAB]:select(g,member,1-weapon)
			elif accept:g.deploy()

func draw(view):
	ui=view
	match ui.game.pause:
		"intro":main_menu()
		"prep":briefing()
		"help":help()
		"abandon":confirm_exit()
	ui=null

func line(x,y,x2,y2,c,w=2):
	ui.draw_line(Vector2(x,y),Vector2(x2,y2),c,w,true)

func arrow(x,y,c):
	line(x-23,y,x,y,c,3)
	line(x-9,y-9,x,y,c,3)
	line(x-9,y+9,x,y,c,3)

func ring(x,y,r,color,filled):
	ui.draw_circle(Vector2(x,y),r,color,true,-1,true)
	ui.draw_circle(Vector2(x,y),r-3,DARK,true,-1,true)
	if filled:ui.draw_circle(Vector2(x,y),r-6,color,true,-1,true)

func logo(x,y):
	# A pair of tracks folding into the letter M.
	ui.draw_polyline(PackedVector2Array([Vector2(x,y+27),Vector2(x,y+2),Vector2(x+14,y+16),Vector2(x+28,y+2),Vector2(x+28,y+27)]),AMBER,5,true)
	line(x-3,y+32,x+31,y+32,AMBER,3)

func shade(both=false):
	for x in range(0,1440,4):
		var a=0.97-0.91*smoothstep(0.16,0.62,x/1440.0)
		if both:a=0.96-0.94*smoothstep(0.215,0.395,minf(x,1440-x)/1440.0)
		ui.rect(x,0,4,810,Color(0.016,0.034,0.052,a))
	for y in range(648,810,3):
		ui.rect(0,y,1440,3,Color(0.016,0.034,0.052,0.94*smoothstep(648,802,y)))
	ui.rect(0,0,1440,7,DARK)
	ui.rect(0,0,484,5,AMBER)
	ui.rect(484,0,82,5,MINT)
	ui.rect(566,0,28,5,Color("ff7769"))

func main_menu():
	shade()
	logo(109,89)
	ui.label("平 安 地 铁",160,113,21,PAPER,true)
	ui.label("PING'AN  METRO",305,112,15,QUIET,true)
	ui.label("流特斯地铁",96,251,94,PAPER,true)
	ui.rect(106,277,80,30,AMBER)
	ui.mid("夜  班",146,300,19,DARK,true)
	ui.label("L U I T E S    M E T R O     /     N I G H T   S H I F T",204,298,15,AMBER,true)
	line(118,nav_rect(0).get_center().y,118,nav_rect(NAV.size()-1).get_center().y,Color("6f848a"),3)
	for i in NAV.size():
		var r=nav_rect(i)
		var y=r.position.y
		var active=i==cursor
		if active:
			ui.rect(151,y,351,r.size.y,AMBER)
			line(119,y+31,151,y+31,AMBER,3)
			arrow(474,y+31,DARK)
		ring(118,y+31,13 if active else 9,AMBER if active else QUIET,active)
		ui.label(NAV[i],176,y+40,26,DARK if active else PAPER,true)
		if i==1:ui.label("[ T ]",335,y+39,17,DARK if active else QUIET,true)
		if i==3:ui.label("[ N ]",335,y+39,17,DARK if active else QUIET,true)
	ui.rect(101,708,1235,1,RULE)
	ui.label("↑ ↓   选择       Enter   确认       N   夜班图鉴与试招",103,757,18,QUIET,true)
	ui.label("22:30    —    00:00",1143,758,21,PAPER,true)
	ui.rect(1117,742,9,14,AMBER)

func back_button():
	var c=PAPER if BACK.has_point(pointer) else QUIET
	ui.label("Esc   返回主界面",73,764,18,c,true)

func trait_icon(x,y,i,c):
	# Distinguish passives by shape as well as line colour.
	match i:
		0:
			for offset in [-10,4]:
				line(x+offset-5,y-10,x+offset+5,y,c,4)
				line(x+offset+5,y,x+offset-5,y+10,c,4)
		1:
			ui.draw_colored_polygon(PackedVector2Array([Vector2(x+3,y-16),Vector2(x-11,y+2),Vector2(x-1,y+2),Vector2(x-6,y+16),Vector2(x+12,y-4),Vector2(x+2,y-4)]),c)
		2:
			ui.rect(x-4,y-13,8,26,c)
			ui.rect(x-13,y-4,26,8,c)

func briefing():
	shade(true)
	var role=Crew.ROLES[member]
	var tint=role.color
	ui.rect(0,0,1440,83,Color("07101aed"))
	logo(72,25)
	ui.label("星湖里",125,56,26,PAPER,true)
	ui.rect(226,32,1,26,RULE)
	ui.label("B 口    /    星湖避难所",249,54,18,QUIET)
	ui.draw_circle(Vector2(1165,44),5,MINT)
	ui.label("备战中   ·   计时暂停",1182,51,18,MINT,true)
	ui.rect(0,82,1440,1,RULE)
	ui.label("出发人选",70,170,38,PAPER,true)
	ui.label("选择一名角色执行本次夜班",73,203,17,QUIET)
	for i in Crew.ROLES.size():
		var m=Crew.ROLES[i]
		var r=member_rect(i)
		var y=r.position.y
		var chosen=i==member
		var focused=r.has_point(pointer)
		ui.draw_rect(r,Color("192934f8") if chosen or focused else Color("0c161fde"))
		ui.draw_rect(r,m.color if chosen else (QUIET if focused else RULE),false,2 if chosen else 1)
		ui.rect(r.position.x,y,5,105,m.color if chosen else Color("38505b"))
		ui.mid("0"+str(i+1),115,y+62,21,m.color,true)
		ui.rect(148,y+22,1,61,RULE)
		ui.label(m.name,172,y+45,26,PAPER,true)
		ui.label(m.skill,173,y+79,18,m.color,true)
		trait_icon(402,y+52,i,m.color if chosen else QUIET)
	ui.label("1 / 2 / 3    或    ↑ ↓   切换人选",74,637,17,QUIET)
	# The live character stands in the middle of the actual station refuge.
	ui.rect(989,140,60,4,tint)
	ui.label(role.name,985,208,48,PAPER,true)
	ui.label(role.role,1162,204,19,QUIET)
	ui.rect(990,233,376,1,RULE)
	trait_icon(1006,276,member,tint)
	ui.label(role.skill,1039,285,25,tint,true)
	ui.label("被动",1318,282,17,QUIET)
	ui.label(role.description,989,330,20,PAPER,true)
	ui.label(role.detail,990,364,17,QUIET)
	ui.label("出发武器",990,419,19,PAPER,true)
	ui.label("← →   切换",1260,418,17,QUIET)
	for i in Crew.WEAPON_NAMES.size():
		var r=weapon_rect(i)
		var chosen=i==weapon
		ui.draw_rect(r,Color(tint,0.16) if chosen else Color("0e1c26df"))
		ui.draw_rect(r,tint if chosen else (QUIET if r.has_point(pointer) else RULE),false,2)
		ring(r.position.x+29,472,10,tint if chosen else QUIET,chosen)
		ui.mid(Crew.WEAPON_NAMES[i],r.position.x+104,480,21,tint if chosen else PAPER,true)
	ui.label("途中按 1 / 2 切换，按 K 装卡或换道岔枪。",990,537,17,QUIET)
	ui.draw_rect(BAR,PAPER if BAR.has_point(pointer) else AMBER)
	ui.label("确认出发",1018,623,25,DARK,true)
	ui.label("Enter",1226,621,18,DARK,true)
	arrow(1333,613,DARK)
	ui.rect(0,681,1440,129,Color("071019ed"))
	ui.rect(70,681,1300,1,RULE)
	back_button()
	ui.rect(275,710,1,72,RULE)
	ui.label("午夜前，把药送到隧道避难所",316,731,22,PAPER,true)
	ui.label("研究中心或白石公园取冷藏箱    →    市立医院取药    →    "+ui.game.rail.rescue_hint(),316,771,18,QUIET)
	ui.label("22:30  —  00:00",1190,732,20,AMBER,true)

func help():
	ui.rect(0,0,1440,810,Color("050d16ee"))
	ui.label("操作说明",92,119,43,PAPER,true)
	ui.label("午夜前取回急救药，送到行车图标出的隧道避难所。",96,167,20,QUIET)
	var groups=[
		["移动与探索",["W A S D","移动"],["Shift / Ctrl","疾跑 / 冲刺"],["右键拖动 / 滚轮","转向 / 缩放"],["C","复位视角"],["Tab / Esc","行车图与暂停"]],
		["乘车与换乘",["E","交互、上下车"],["E","楼梯与设施"],["G","跳下月台"],["1 / 2","坐下后选择候车"],["Esc","放弃等待"]],
		["战斗与救援",["1 / 2","维修锤 / 当前枪械"],["左键 / 空格","朝光标射击或挥锤"],["K / X","装卡换枪 / 强化锤击"],["Q / F","震荡 / 缓滞场"],["R / H","应急修复 / 急救包"]]
	]
	for i in groups.size():
		var x=96+432*i
		var col=Crew.ROLES[i].color
		ui.rect(x,220,384,3,col)
		ui.label(groups[i][0],x,274,26,col,true)
		for j in 5:
			var entry=groups[i][j+1]
			ui.label(entry[0],x,342+j*57,18,PAPER,true)
			ui.label(entry[1],x+156,342+j*57,18,QUIET)
	ui.rect(96,623,1248,1,RULE)
	ui.label("按 N 暂停查阅图鉴。按 1 / 2 / 3 / 4 查看怪物、卡牌、藏品和术语文档。悬停术语看简释，点击查看详情。",96,676,19,AMBER)
	ui.label("清空当前阶段的全站敌人后可在月台长椅快速候车。车内可坐下等待到站。",96,718,18,QUIET)
	back_button()

func confirm_exit():
	ui.rect(0,0,1440,810,Color("030b13db"))
	ui.rect(404,257,632,306,DARK)
	ui.rect(404,257,632,4,AMBER)
	ui.mid("结束本次夜班？",720,340,33,PAPER,true)
	ui.mid("返回主界面将丢失本局进度。",720,394,21,QUIET)
	ui.draw_rect(CANCEL,Color("263844") if CANCEL.has_point(pointer) else Color("192831"))
	ui.draw_rect(ABANDON,PAPER if ABANDON.has_point(pointer) else AMBER)
	ui.mid("Esc   继续本局",599,483,19,PAPER,true)
	ui.mid("Enter   返回主界面",839,483,19,DARK,true)
