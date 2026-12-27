extends Node3D

const Rail = preload("res://rail.gd")
const Art = preload("res://art.gd")
const Audio = preload("res://audio.gd")
const UI = preload("res://hud.gd")
const Items = preload("res://items.gd")
const Market = preload("res://market.gd")
const CardPool = preload("res://combat/card_pool.gd")
const Loadout = preload("res://loadout.gd")
const Battlefield = preload("res://combat/battlefield.gd")
const Bestiary = preload("res://combat/bestiary.gd")
const Rules = preload("res://combat/session.gd")
const Crew = preload("res://crew.gd")
const Dispatch = preload("res://ui/dispatch.gd")
const BASE_STATION = 2
@export var player_outfit: PackedScene = preload("res://actors/trench.tscn")
var dispatch = Dispatch.new()
var armory = preload("res://ui/armory.gd").new()
var guide = preload("res://ui/monster_guide.gd").new()
var passive_time := 0.0
var passive_heal := 0
var release_attack := false
var portrait_light:OmniLight3D
var battle = Battlefield.new(self)
var projectiles = preload("res://combat/projectile_view.gd").new(battle,UI.SCHOOLS,UI.RED)
var last_attacker = ""
var seat_map = false
const BASE_HP = Rules.BASE_HP
const Rooms = preload("res://rooms.gd")
const WORK = Rooms.JOBS
var plan=Rooms.new()
var area=0
var run_seed=0
var stamina=100.0
var rest=0.0
var tired=false
var unlocked=[]
var serviced=[]
var safe_cars=[]
var waiting=0.0
var choices=[]
const Threats=preload("res://threats.gd")
var threats=Threats.new()
var yaw=0.10
var rotating := false
var aim_cursor := Vector2.ZERO
const TILT=0.6
const Tunnel=preload("res://tunnel.gd")
var tunnel=Tunnel.new()
var impacts=[]
var hit_stop=0.0
var fallen=[]
var driver
const SWING_TIME=Rules.HAMMER_DELAY
const CONTACT=0.18
var winding=false
var focus=Vector3.ZERO
var seat=Vector3.ZERO
var before_seat=Vector3.ZERO
var traded=[]

var route_grid=AStarGrid2D.new()
var next_path=0.0
var sprinting=false

const NOTES = [
	["旧监控室 · 二十七年前的报纸","平安地铁与幸福基金会合作，公益建造地下避难所。","沈月琴在采访里说，要为未来可能的危机做些准备。","那时一号线都还没通车。谭淼盯着旁边的合影看了很久。"],
	["海洋研究中心 · 观测记录","二十九年前，流特斯近海。","重复信号来自海床下方，疑似前文明遗物。","下一页只有一行小字。经费由平安地铁提供。"],
	["星湖里 · 据点留言","净水从今晚起按人头领。","有人找林玉芝的话，告诉他她去了商场地下一层。","纸条背面还画着一张粗糙的二号线线路图。"],
	["白石公园 · 沾水的工作牌","塑封里进了水。只能看清「隧道挖掘组」几个字。","我把它擦干，收进衣兜。","刚才往楼梯上走的那个白裙女人，又不见了。"],
	["市立医院 · 交班簿","楼梯尽头的水还悬在那里。","今天来了个穿白制服的司机，指尖像被切掉了一小截。","他说，他妻子每天都坐地铁去研究中心。"],
	["旧港口 · 泛黄的照片","码头旁边的渔场。一个少年，手上贴满创可贴。","身旁的女孩笑得眯起了眼睛。","照片背面用铅笔写着两个字。周舷。"]
]
var found = []
var rail = Rail.new()
var art = Art.new()
var sound = Audio.new()
var hud = UI.new()
var player:Node3D
var swing:Node3D
var t = 0.0
var stop = 0
# Existing facilities and supplies use these properties on the local actor.
var hp:int:
	get:return battle.local_actor.hp
	set(value):battle.local_actor.hp=value
var max_hp:int:
	get:return battle.local_actor.max_hp
	set(value):battle.local_actor.max_hp=value
var box = false
var meds = false
var loadout = Loadout.new()
var looted = []
var searched_rooms = []
const REPORT = ["研究中心 · 海床调查报告","重复信号停止后的第七分钟，海面又升高了两厘米。","有人把发生器的坐标用黑笔涂掉了。","封底夹着一张仍然有效的冷库通行证。"]
var used = []
var cards = []
var box_cards = []
var found_card = ""
var found_card_time = 0.0
var medkits = 0
var strikes:int:
	get:return battle.local_actor.cells
	set(value):battle.local_actor.cells=maxi(value,0)
var coins:int:
	get:return battle.local_actor.coins
	set(value):battle.local_actor.coins=value
var shop_stock = []
var shop_choice = 0
var shop_feedback = ""
var sold_gear = []
var shop_id="shop"
var shop_name="便利柜"
var completed_events=[]
var frequency=false
var broadcast=false
var enemies = []
var pause = ""
var message = ""
var msg_time = 0.0
var powered = false
var riding = {}
var underway = false

var killed:int:
	get:return battle.local_actor.kills
	set(value):battle.local_actor.kills=value
var facing = Vector3(0,0,1)
var dash_dir = Vector3.ZERO
var dash = 0.0
var cool = 0.0
var hit = 0.0
var invuln = 0.0
var frames = 0
var test = false
var capture = false
var visited = [0]
var zoom = 35.5


func setup_run(value:int,classic:=false):
	run_seed=value
	rail=Rail.new()
	if not classic:rail.generate(value)
	plan.network=rail
	tunnel.network=rail
	threats.setup(value,rail)

static func window_title(development:bool) -> String:
	var title=ProjectSettings.get_setting("application/config/name")
	var version=ProjectSettings.get_setting("application/config/version","")
	if version!="":title+=" v"+version
	return title+("（开发版）" if development else "")

func _ready():
	var title=window_title(OS.has_feature("editor"))
	get_window().title=title
	# Godot appends " (DEBUG)" to the native caption after setting Window.title.
	if OS.is_debug_build():DisplayServer.window_set_title.call_deferred(title)
	randomize()
	test = "--test" in OS.get_cmdline_user_args()
	capture = "--capture" in OS.get_cmdline_user_args()
	run_seed=17 if test or capture else randi()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):run_seed=arg.trim_prefix("--seed=").to_int()
	setup_run(run_seed,test or capture)
	add_child(sound)
	add_child(art)
	art.setup()
	add_child(projectiles)
	player = art.hero(player_outfit)
	driver=player.get_node("Driver")
	portrait_light=art.light(player,1.25,2.95,-0.65,"ffad58",8.0,6.5)
	portrait_light.light_cull_mask=driver.layers
	portrait_light.visible=false
	swing = art.ring(player,"ffd58a",2.75,0.1)
	swing.visible = false
	hud.game = self
	add_child(hud)
	if get_tree().has_meta("playtest_room"):
		var args=get_tree().get_meta("playtest_room")
		get_tree().remove_meta("playtest_room")
		start_preview(args[0],args[1],args[2])
	else:
		enter(0,0,-1,0)
		if test:call_deferred("run_test")
		elif not capture:show_intro()

func show_intro():
	# The title's train is staged independently of this run's timetable.
	if area!=0 or stop!=0:enter(0,0,-1,0)
	pause="intro"
	portrait_light.visible=true
	driver.lighting.set_shader_parameter("portrait",true)
	var trip=rail.service(0,0,0,0)
	art.move_train(trip,trip.arrival+1)
	art.markers.hall.visible=false
	for lamp in art.lamps:lamp.visible=true
	player.get_child(3).visible=false
	driver.heading=PI # Face the waiting train, then turn to camera at briefing.
	driver.pose("idle",0.0)
	art.camera.fov=29.0
	art.camera.position=Vector3(1.85,4.32,11.9)
	art.camera.look_at(Vector3(-1.70,1.26,-2.2))
	sync_actors()
	art.look.sync(art.camera)

func prepare_night():
	if pause!="intro":return
	pause="prep"
	var before=visited.duplicate()
	enter(BASE_STATION,Rooms.ANNEX,Rooms.HALL)
	visited=before
	var stage=art.stage
	var mark=stage.get_node("Briefing")
	player.position=mark.global_position
	for marker in art.markers.values():marker.visible=false
	for lamp in art.lamps:lamp.visible=true
	stage.get_node("Shell/RefugeSign").visible=false
	stage.get_node("Shell/RefugeInfo").visible=false
	mark.get_node("Sign").visible=true
	player.get_child(3).visible=false
	art.camera.position=mark.get_node("Camera").global_position
	art.camera.look_at(player.position+Vector3.UP*1.48)
	art.camera.fov=49.0
	art.look.sync(art.camera)
	preview_member()

func preview_member():
	var angle=[0.75,-0.75,0.0][dispatch.member]
	if dispatch.weapon==1:angle=-0.78 if dispatch.member==1 else 0.78
	driver.heading=angle
	driver.pose("field" if dispatch.weapon==1 else "idle",0.0)
	sync_actors()

func deploy(training:=false,trial_species:=""):
	if pause!=("intro" if training else "prep"):return
	var weapon=1 if training else dispatch.weapon
	if not battle.rules.deploy(Battlefield.LOCAL_ID,dispatch.member,weapon,training):return
	visited=[BASE_STATION]
	if training and trial_species!="":
		var room=threats.trial_room(trial_species)
		visited=[room.x]
		enter(room.x,room.y,-1 if room.y in Rail.PLATFORMS else Rooms.HALL)
		if area in Rooms.INTERIORS:place_trial_enemies()
	elif training:
		enter(BASE_STATION,Rail.PLATFORMS[rail.primary(BASE_STATION)],-1)
	else:
		art.stage.get_node("Briefing/Sign").visible=false
		art.stage.get_node("Shell/RefugeSign").visible=true
		art.stage.get_node("Shell/RefugeInfo").visible=true
	# No mouse or space press that selected the button can fire a weapon.
	release_attack=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_SPACE)
	leave_intro()
	driver.pose("field" if weapon==1 else "idle",0.0)
	if training and trial_species!="":
		notify("试招  /  "+Bestiary.BOOK[trial_species].name+"    ·    N  查看弱点    /    K  全卡装配",4)
	elif training:
		notify("战斗试玩    N  夜班图鉴    /    K  全卡装配    /    F  消解来弹",5)
	else:
		notify("%s  /  %s已生效   ·   从 B 口返回站厅，午夜前为谭淼送药"%[Crew.ROLES[dispatch.member].name,Crew.ROLES[dispatch.member].skill],5)

func place_trial_enemies():
	# Start within sight on the generated, connected floor. In the freezer,
	# face each other across the insulating curtain whenever the path is clear.
	var first=enemies[0]
	if first.species=="rime" and plan.cells.get(Vector2i(-8,9),false):
		player.position=Vector3(-8,0,9)
	for m in enemies:
		var origin=player.position if m==first else first.body.position
		var distance=6.0 if m==first else 2.5
		var best=INF
		for cell in plan.cells:
			if not plan.cells[cell]:continue
			var point=Vector3(cell.x,0,cell.y)
			if m.species=="rime" and point.z>=Bestiary.CURTAIN_Z:continue
			if point.distance_to(player.position)<4.0:continue
			var score=absf(origin.distance_to(point)-distance)
			if m.species=="rime":score+=absf(point.x+8)*0.3
			if score>=best or not plan.clear_path(origin,point):continue
			m.body.position=point
			best=score
		m.unit.pos=m.body.position
		m.sprite.face(player.position-m.body.position)

func leave_intro():
	pause=""
	aim_cursor=get_viewport().get_mouse_position()
	portrait_light.visible=false
	driver.lighting.set_shader_parameter("portrait",false)
	player.get_child(3).visible=true
	driver.face(facing)
	update_world()
	update_camera(1.0)

func start_preview(zone,index,line):
	if zone==Rooms.SHELTER:
		index=rail.rescue
		line=rail.rescue_line
	if not line in rail.lines_at(index):line=rail.primary(index)
	if zone in [Rooms.TUNNEL,Rooms.SIDE] or zone==Rooms.SHELTER:
		tunnel.begin(index,line,0)
	if zone==Rooms.CAR:
		var a=rail.service(index,line,0,0)
		t=a.arrival+1
		riding=a
	if zone==Rooms.SIDE:
		tunnel.room_id="preview"
	enter(index,Rail.PLATFORMS[line] if zone==0 else zone,Rail.PLATFORMS[line])
	notify("单场景试玩  /  "+room_name(),2)
	print("Preview: ",art.stage.scene_file_path," / ",room_name())

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not test and not capture:
		if pause=="cards": armory.drag={}
		elif pause=="bestiary" and guide.workbench!=null: guide.workbench.drag={}
		elif pause=="": pause="map"

func room_name():
	if area==Rooms.TUNNEL:return Rail.CODES[tunnel.line]+" 线隧道"
	if area==Rooms.SIDE:return "检修室"
	if area in Rail.PLATFORMS:return Rail.CODES[Rail.line_for(area)]+" 线月台"
	if area==Rooms.CAR:return str(riding.id)+" 次车厢"
	if area==Rooms.SHELTER:return "隧道避难所"
	if area==Rooms.HALL:return "站厅 · "+plan.hall.zone(player.position)
	return "A 口 · "+Rooms.NAMES[stop] if area==Rooms.WING else "B 口 · "+Rooms.BRANCH_NAMES[stop]

func enter(index,where,from,track=0):
	stop=index
	area=where
	if not stop in visited:visited.append(stop)
	clear_mobs()
	powered=false
	var view=get_node_or_null("Platform")
	if view and area not in Rail.PLATFORMS:
		view.free()
		view=null
	if not view:view=Rooms.scene(index,area).instantiate()
	plan.build(index,area,from,track,run_seed,view)
	art.build_room(plan,view)
	if area==Rooms.CAR:
		view.get_node("Walls").setup_traffic(art,rail,riding)
	if area==Rooms.TUNNEL:
		tunnel.build(view,run_seed)
		plan.spawn=tunnel.spawn
	art.look.dress(plan,view)
	if area in Rooms.INTERIORS:
		plan.configure_grid(route_grid)
	next_path=0
	dash=0
	hit=0
	winding=false
	swing.visible=false
	player.position=plan.spawn
	driver.face(facing)
	driver.position.y=0
	driver.modulate=Color.WHITE
	driver.pose("idle",0.0)
	invuln=0.7
	waiting=0
	msg_time=0
	if riding:
		var g=RandomNumberGenerator.new()
		g.seed=run_seed+173*riding.id
		if g.randf()<0.18 and not riding.id in safe_cars:
			add_enemy(plan.spawns[0][0],g.randi_range(0,1),0)
			notify("车厢有异常 · 清理后才能整理和候车")
	if area==Rooms.TUNNEL:
		tunnel.update(self,0)
	else:update_world()
	if not riding and area in threats.groups[stop]:spawn_roster()
	update_camera(1.0)

func notify(txt,seconds=2.6):
	message=txt
	msg_time=seconds

func station_hint(index):
	if index in completed_events:return "人已经离开，站厅安静了下来"
	if rail.roles[index]==Rail.Role.BATTLE and threats.count(index,Rooms.HALL)==0:return "闸机后已经安静下来"
	if index==rail.rescue:return "救援灯指向 "+Rail.CODES[rail.rescue_line]+" 线上轨"
	return Rail.HINTS[rail.roles[index]]

func objective():
	if box and meds:
		if area==Rooms.SHELTER:return "靠近避难所的交药点 · 按 E 交药"
		if area==Rooms.TUNNEL and tunnel.has_shelter():return "沿上轨外侧寻找避难所入口"
		if stop==rail.rescue and Rail.line_for(area)==rail.rescue_line:return "上轨 G 入隧道 · 前行 92 米交药"
		return rail.rescue_hint()
	if area==Rooms.ANNEX:
		if stop==1 and not box:
			return "已授权 · 到 A 口实验室取箱" if 1 in unlocked else "密库里的调查报告附有冷库通行证"
		if stop==2 and not Vector2i(stop,area) in searched_rooms:return "安全区 · 可在互助站恢复并领取急救包"
	if area==Rooms.WING and stop in [1,4] and not stop in unlocked and not (box if stop==1 else meds):
		return "先启动冷库终端" if stop==1 else "先取领药凭条"
	if area==Rooms.HALL:
		var zone=plan.hall.zone(player.position)
		if powered and zone in ["已安检区","进站安检"]:return "沿青色箭头进闸 · 前往月台"
		var direction="前往出口"
		if zone in ["付费区","闸机"]:direction="出闸走黄线" if powered else "任选闸道出站"
		elif powered and zone=="出站通道":direction="走黄色出站通道"
		if stop in [1,3] and not box:return direction+" · A 口"+Rooms.NAMES[stop]+"取箱"
		if stop==4 and not meds:return direction+" · A 口急诊药房取药"
	if area==Rooms.WING and stop==1 and not box:return "已授权 · 前往冷藏区取箱"
	if area==Rooms.WING and stop==4 and not meds:return "已领凭条 · 到取药窗口拿急救药"
	if box:return "市立医院 · 站厅 A 口进急诊药房"
	if meds:return "研究中心或白石公园 · 取冷藏箱"
	return "研究中心或白石公园取箱，再取药"

func available(s):
	match s.id:
		"contact":return not stop in completed_events
		"supply":return not tunnel.searched.has(tunnel.room_id)
		"gear":return not stop in looted
		"stash":return not Vector2i(stop,area) in searched_rooms
		"switch":return not stop in unlocked
		"job":return area==Rooms.SHELTER or (not stop in used and not (box and stop in [1,3]))
	return true

func nearest():
	var best={}
	var radius=Rooms.Fixture.USE_RADIUS if area!=Rooms.CAR else 2.0
	for s in plan.spots:
		if not available(s):continue
		if plan.hall and s.id.begins_with("line") and not plan.hall.is_paid(player.position):continue
		var d=player.position.distance_to(s.pos)
		if d<radius:
			if s.id in ["shop","shop_alt","dealer","contact"] and (plan.hall.zone(player.position)!="非付费区" or not plan.clear_path(player.position,s.pos)):continue
			radius=d
			best=s
	return best

func track_here():
	if area not in Rail.PLATFORMS:return -1
	if absf(player.position.z-plan.tracks[0].z)<4.68:return 0
	if absf(player.position.z-plan.tracks[1].z)<5.12:return 1
	return -1

func exit_open():
	return not riding.is_empty() and Rail.can_pass(t-riding.arrival)

func door_message(age):
	return "车门开启中" if age<Rail.DOOR_TIME else "车门关闭中"

func action():
	if area==Rooms.TUNNEL:
		var d=tunnel.near(player.position)
		return d.title if d else ""
	var track=track_here()
	if track>=0:
		var a=rail.service(stop,Rail.line_for(area),track,t)
		if a.arrival<=t and not Rail.can_pass(t-a.arrival):return door_message(t-a.arrival)
		return ("上车  " if a.arrival<=t else "候车  ")+str(a.id)+"  →  "+Rail.NAMES[a.next]
	var s=nearest()
	if not s:return ""
	if s.id.begins_with("exit"):
		if underway:return "车门已关"
		return "下车 · "+Rail.NAMES[stop] if exit_open() else door_message(t-riding.arrival)
	if s.id.begins_with("wait"):
		if riding:return "坐下 · 等到下一站"
		var n=threats.count(stop)
		return "坐下候车" if n==0 else "长椅未解锁 · 全站剩余 %d 只"%n
	if s.id=="pack":return "整理装备 / 取用急救包"
	if s.id in ["shop","shop_alt","dealer"]:return s.title+" · 购买道具"
	if s.id=="contact":return "与"+s.title+"交谈"
	if s.id=="job":
		if area==Rooms.SHELTER:return "交付药品" if meds and box else "查看避难所"
		if stop in [1,4] and not stop in unlocked:return "需要冷库授权" if stop==1 else "需要领药凭条"
		if stop in [1,3,4] and not cabinet_ready():return "断电 · 清空本区怪物可开柜"
		if stop==5:
			var line=rail.primary(stop)
			return "进入 "+Rail.CODES[line]+" 线隧道 · 往"+Rail.NAMES[rail.service(stop,line,0,t).next]
		if stop==2:return "休整 · 恢复最多 20 点生命"
	return s.title

func interact():
	if waiting>t or pause!="":return
	if area==Rooms.TUNNEL:
		use_door()
		return
	var track=track_here()
	if track>=0:
		var a=rail.service(stop,Rail.line_for(area),track,t)
		if not Rail.can_pass(t-a.arrival):return
		riding=a
		enter(stop,Rooms.CAR,area,track)
		return
	var s=nearest()
	if not s:return
	if s.id.begins_with("exit"):
		if exit_open():
			var a=riding
			riding={}
			enter(stop,Rail.PLATFORMS[a.line],Rooms.CAR,a.track)
		return
	match s.id:
		"hall":
			if area in [Rooms.SIDE,Rooms.SHELTER]:enter(tunnel.home,Rooms.TUNNEL,area)
			else:enter(stop,Rooms.HALL,area)
		"supply":
			open_box(Items.cache_choices(loadout.unused_ids(),run_seed+tunnel.room_id.hash()))
		"line0","line1","line2":enter(stop,Rail.PLATFORMS[int(s.id.right(1))],area)
		"contact":
			pause="event"
		"shop","shop_alt","dealer":
			shop_id=s.id
			shop_name=s.title
			shop_stock=Market.stock(run_seed,stop,shop_id,rail.dealer)
			shop_choice=0
			shop_feedback=""
			pause="shop"
		"wing","wing_b":enter(stop,Rooms.EXITS[s.id],area)
		"archive":
			if not 1 in unlocked:unlocked.append(1)
			pause="note"
		"stash":
			searched_rooms.append(Vector2i(stop,area))
			art.markers.stash.visible=false
			if stop==2:
				hp=max_hp
				stamina=100.0
				tired=false
				medkits+=1
				notify("补给已领 · 恢复生命和体力，急救包 +1")
			elif stop==4:Items.Supplies.new(2,0).grant(self)
			elif area==Rooms.WING or stop==3:Items.Supplies.new(0,0,4).grant(self)
			else:Items.Supplies.new(1,0,2).grant(self)
		"switch":
			unlocked.append(stop)
			notify("已授权 · 前往冷藏箱" if stop==1 else "已取凭条 · 前往急救药柜")
		"note":
			if not stop in found:found.append(stop)
			pause="note"
		"gear":
			var ids=CardPool.order(run_seed,box_id()+"/gear",loadout.unused_ids())
			var offers=ids.slice(0,3).map(Items.get_def)
			while offers.size()<3: offers.append(Items.hall_fallback(offers.size()))
			open_box(offers)
		"pack","wait","wait2":
			if not riding and threats.count(stop)>0:
				notify(threats.summary(stop),5)
				return
			if riding and enemies:
				notify("先清理车内怪物")
				return
			if s.id=="pack":
				pause="pack"
				return
			seat=s.pos
			choices=[]
			if riding:
				choices.append([riding.arrival+Rail.STEP,"下一站 · "+Rail.NAMES[riding.next]])
			else:
				for a in rail.trains(stop,t,Rail.line_for(area)):
					var title=("上轨 → " if a.track==0 else "下轨 ← ")+Rail.NAMES[a.next]
					choices.append([a.arrival,title])
			pause="wait"
		"job":job()

func wait_for(i):
	if i>=choices.size():return
	var target=choices[i][0]
	pause=""
	if target<=t:
		notify("车已停靠，直接到对应黄线上车。")
		return
	if target>=Rail.LIMIT:
		notify("这班车在停运前无法抵达。")
		return
	before_seat=player.position
	dash=0
	hit=0
	winding=false
	battle.cancel_swing()
	swing.visible=false
	driver.modulate=Color.WHITE
	art.sit(player,seat,not riding.is_empty())
	waiting=target

func stand():
	if waiting<=0:return
	player.position=constrain(before_seat)
	driver.position.y=0
	driver.face(facing)
	driver.pose("idle",0.0)
	waiting=0

func cabinet_ready():
	return powered or loadout.has_ability("offline_power") or threats.count(stop,area)==0

func counter_key():
	return "%d/%s"%[stop,shop_id]

func shop_unavailable(offer) -> String:
	return Market.unavailable(self,offer)

func buy(i:int):
	if pause!="shop" or area!=Rooms.HALL or i<0 or i>=shop_stock.size():return
	shop_choice=i
	shop_feedback=Market.buy(self,shop_stock[i])

func sync_loadout():
	max_hp = BASE_HP + loadout.max_hp_bonus()
	hp = mini(hp,max_hp)

func equip_item(id):
	loadout.equip(id)
	sync_loadout()
	Items.get_def(id).on_equip(self)

func swap_last_item():
	if not loadout.can_swap():return
	var replacement=loadout.unused_ids()[0]
	var old=loadout.unequip_last()
	loadout.equip(replacement)
	sync_loadout()
	Items.get_def(old).on_unequip(self)
	Items.get_def(replacement).on_equip(self)

func set_gear(ids):
	loadout.set_gear(ids)
	sync_loadout()

func job():
	if area==Rooms.SHELTER:
		if meds and box:
			if frequency:pause="ending"
			else:finish(true)
		else:notify("需要冷藏箱和急救药")
		return
	if stop in [1,4] and not stop in unlocked:return
	if stop in [1,3,4] and not cabinet_ready():return
	if stop==5:
		tunnel.begin(5,rail.primary(stop),0)
		enter(5,Rooms.TUNNEL,area)
		return
	used.append(stop)
	if stop in [1,3]:box=true
	elif stop==4:meds=true
	else:hp=mini(max_hp,hp+20)
	notify("已取得"+WORK[stop] if stop in [1,3,4] else "稍作休整，恢复了体力")

func drop_to_track():
	var track=track_here()
	if track<0:return
	var a=rail.service(stop,Rail.line_for(area),track,t)
	if a.arrival-t<3.8 or a.arrival-t>Rail.PERIOD-Rail.DWELL-3.8:
		notify("列车正在通过，待轨道空出再跳。")
		return
	tunnel.begin(stop,Rail.line_for(area),track)
	enter(stop,Rooms.TUNNEL,area)
	notify("沿黄线外侧步行 · 楼梯通往月台",3)

func use_door():
	var d=tunnel.near(player.position)
	if not d:return
	if d.id in ["west","east"]:
		var west=d.id=="west"
		enter(tunnel.left if west else tunnel.right,Rail.PLATFORMS[tunnel.line],Rooms.TUNNEL,0 if west else 1)
		return
	tunnel.returning=d.pos
	tunnel.room_id=d.id
	if d.id=="shelter":enter(rail.rescue,Rooms.SHELTER,Rooms.TUNNEL)
	else:enter(tunnel.home,Rooms.SIDE,Rooms.TUNNEL)

func box_id() -> String:
	return "room/"+tunnel.room_id if area==Rooms.SIDE else "hall/%d"%stop

func open_box(offers:Array):
	cards=offers
	box_cards=[] if battle.local_actor.training else CardPool.box(run_seed,box_id())
	pause="gear"

func gain_card(source:String,key:=""):
	if battle.local_actor.training: return
	if key=="": key=CardPool.drop(run_seed,source)
	if not battle.rules.acquire_card(Battlefield.LOCAL_ID,key,source).is_empty():
		found_card=key
		found_card_time=4.0

func choose(i):
	if pause!="gear" or i<0 or i>=cards.size():return
	if not box_cards.is_empty(): gain_card(box_id(),box_cards[i])
	if area==Rooms.SIDE:
		tunnel.searched[tunnel.room_id]=true
		art.markers.supply.visible=false
	else:
		looted.append(stop)
		art.markers.gear.visible=false
	cards[i].grant(self)
	cards=[]
	box_cards=[]
	pause=""
	sound.play("item")

func use_medkit():
	if medkits<=0 or hp>=max_hp or waiting>t:return
	var heal=mini(Items.KIT_HEAL,max_hp-hp)
	medkits-=1
	hp+=heal
	notify("使用急救包 · 生命 +%d"%heal)

func finish(win):
	pause = "win" if win else "lose"
	sound.play(pause)

func choose_event(choice):
	if pause!="event" or stop in completed_events or choice not in [1,2]:return
	match rail.roles[stop]:
		Rail.Role.RADIO:
			if choice==1:
				frequency=true
				notify("已记下应答频率 · 交药时可接通救援广播",5)
			else:
				medkits+=2
				notify("收到守台人的急救包 × 2")
		Rail.Role.TRADE:
			if choice==1:
				if medkits<1:return
				medkits-=1
				coins+=5
				notify("交出 1 个急救包 · 获得 5 金币")
			else:
				coins+=3
				notify("收下遗失的零钱 · 金币 +3")
		_:return
	completed_events.append(stop)
	art.markers.contact.visible=false
	pause=""

func close_map():
	pause="wait" if seat_map else ""
	seat_map=false

func sync_mouse():
	if pause!="":rotating=false
	if DisplayServer.get_name()=="headless":return
	var mode=Input.MOUSE_MODE_VISIBLE
	if rotating:mode=Input.MOUSE_MODE_CAPTURED
	elif pause=="" and waiting<=t and battle.local_actor.weapon=="gun":mode=Input.MOUSE_MODE_HIDDEN
	if Input.mouse_mode==mode:return
	var restore=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode=mode
	if restore:get_viewport().warp_mouse(aim_cursor)

# The cursor picks a point at chest height. Combat resolves hits in XZ.
func gun_target() -> Vector3:
	var camera=art.camera
	var start=player.position+Vector3.UP*Battlefield.SHOT_HEIGHT
	var target=Plane(Vector3.UP,start.y).intersects_ray(
		camera.project_ray_origin(aim_cursor),camera.project_ray_normal(aim_cursor))
	if target==null:return player.position+facing*Rules.GUN_RANGE
	return Vector3(target.x,player.position.y,target.z)

func gun_aim() -> Vector3:
	var delta=gun_target()-player.position
	return delta.normalized() if delta.length_squared()>0.0001 else facing

func fire_pose(direction:Vector3) -> Vector3:
	if dash>0 or battle.local_actor.weapon!="gun":
		return driver.firing_muzzle(direction)
	# A click can precede the next movement tick or follow a camera turn.
	# Select the firing cel before sampling its muzzle, keeping the current gait.
	driver.face(direction)
	var back=art.camera.global_basis.z
	driver.sync_view(atan2(back.x,back.z))
	driver.pose("field",0.25,driver.gait_frame if driver.action=="field" else -1)
	return driver.muzzle_position()

func _unhandled_input(e):
	if e is InputEventMouse and not rotating:aim_cursor=e.position
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if not e.pressed:release_attack=Input.is_physical_key_pressed(KEY_SPACE)
		elif pause!="":release_attack=true
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_N:
		if pause in ["map","shop","prep","gear"] or (pause=="cards" and armory.drag.is_empty()):
			guide.open(self)
			return
	if pause=="cards":
		armory.handle(self,e)
		return
	if pause=="bestiary":
		guide.handle(self,e)
		return
	if pause in ["intro","prep","help","abandon"] or (pause in ["map","win","lose"] and e is InputEventMouseButton):
		dispatch.handle(self,e)
		return
	if pause=="shop":
		if e is InputEventMouse:
			var hover=hud.store.hit(e.position*Vector2(1440,810)/hud.size.max(Vector2.ONE),shop_choice)
			if hover>=0 and hover!=shop_choice:
				shop_choice=hover
				shop_feedback=""
			if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
				buy(hover)
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode>=KEY_1 and e.keycode<=KEY_6:buy(e.keycode-KEY_1)
			if e.keycode in [KEY_ENTER,KEY_KP_ENTER]:buy(shop_choice)
			if e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
				var step={KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-3,KEY_DOWN:3}[e.keycode]
				shop_choice=posmod(shop_choice+step,shop_stock.size())
				shop_feedback=""
			if e.keycode in [KEY_ESCAPE,KEY_E]:
				shop_stock.clear()
				pause=""
		return
	if pause=="gear" and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		for i in cards.size():
			if hud.store.box_rect(i).has_point(e.position*Vector2(1440,810)/hud.size.max(Vector2.ONE)):
				choose(i)
				break
		return
	if e is InputEventMouseMotion and pause=="" and rotating:
		yaw=wrapf(yaw-e.relative.x*0.004,-PI,PI)
	if e is InputEventMouseButton and pause=="" and e.button_index==MOUSE_BUTTON_RIGHT:
		rotating=e.pressed
		sync_mouse()
		return
	if e is InputEventMouseButton and e.pressed and pause=="":
		# Use the click position even for a tap that ends between process ticks.
		if e.button_index==MOUSE_BUTTON_LEFT and not release_attack and battle.local_actor.weapon=="gun":
			battle.input("basic")
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: zoom = maxf(13,zoom-2)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(38,zoom+2)
	if not (e is InputEventKey and e.pressed and not e.echo):return
	var k = e.keycode
	if pause in ["event","ending"]:
		if k in [KEY_ESCAPE,KEY_E]:pause=""
		elif k in [KEY_1,KEY_2]:
			if pause=="event":choose_event(k-KEY_1+1)
			else:
				broadcast=k==KEY_2
				finish(true)
		return
	if waiting>t and pause=="" and k in [KEY_ESCAPE,KEY_E]:
		stand()
		return
	if pause=="map" and (k in [KEY_TAB,KEY_ESCAPE,KEY_M] or (seat_map and k==KEY_E)):
		close_map()
		return
	if pause=="module":
		if k in [KEY_ESCAPE,KEY_E]:pause="pack"
		elif k>=KEY_1 and k<=KEY_5:battle.input("module",k-KEY_1)
		return
	if pause=="wait":
		if riding and k==KEY_3:
			seat_map=true
			pause="map"
			return
		if k in [KEY_1,KEY_2]:wait_for(k-KEY_1)
		if k in [KEY_ESCAPE,KEY_E]:pause=""
		return
	if pause=="pack":
		if k==KEY_3:pause="module"
		if k==KEY_2 and not riding.id in traded and loadout.can_swap():
			swap_last_item()
			traded.append(riding.id)
		if k==KEY_1 and not riding.id in serviced and hp<max_hp:
			hp=mini(hp+Items.CAR_HEAL,max_hp)
			serviced.append(riding.id)
		if k in [KEY_ESCAPE,KEY_E]:pause=""
		return
	if pause=="map" and k==KEY_B:
		pause="abandon"
		return
	if pause=="note":
		if k in [KEY_ENTER,KEY_SPACE,KEY_E,KEY_ESCAPE]:
			pause=""
		return
	if pause in ["win","lose"]:
		if k in [KEY_R,KEY_ESCAPE]:get_tree().reload_current_scene()
		return
	if pause=="gear":
		if k==KEY_ESCAPE:
			cards=[]
			box_cards=[]
			pause=""
		if k in [KEY_1,KEY_2,KEY_3]:choose(k-KEY_1)
		return
	if k in [KEY_TAB,KEY_ESCAPE,KEY_M]:
		pause = "map"
		return
	if pause!="":return
	match k:
		KEY_N:
			if waiting<=t:guide.open(self)
		KEY_K:
			if waiting<=t:armory.open(self)
		KEY_1:battle.input("hammer")
		KEY_2:battle.input("gun")
		KEY_X:battle.input("amplify")
		KEY_Q:battle.input("pulse")
		KEY_F:battle.input("slow")
		KEY_R:battle.input("heal")
	if k==KEY_C:
		yaw=0.10
		zoom=35.5
	if k==KEY_H:use_medkit()
	if k==KEY_G:drop_to_track()
	if k==KEY_E:interact()
	if k==KEY_CTRL and waiting<=t:try_dash()

func try_dash():
	if cool<=0 and stamina>=26 and not tired:
		spend(26)
		dash_dir = direction()
		if not dash_dir:dash_dir = facing
		dash = 0.16
		hit=0
		winding=false
		battle.cancel_swing()
		swing.visible=false
		cool = loadout.dash_cooldown(1.42)
		invuln = maxf(invuln,0.29)
		sound.play("dash")

func direction():
	var x = int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))
	var z = int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))
	return Vector3(x,0,z).normalized().rotated(Vector3.UP,yaw)

func spend(n):
	stamina=maxf(0,stamina-n)
	rest=0.8
	if stamina<0.1:tired=true

func stamina_tick(dt,moving,held):
	rest-=dt
	sprinting=held and moving and dash<=0 and not tired and stamina>0
	if sprinting:spend(Crew.sprint_rate(battle.local_actor.member)*dt)
	elif rest<=0:
		stamina=minf(100,stamina+22*dt)
		if stamina>=26:tired=false

func constrain(v):
	return plan.constrain(v)

func clear_mobs():
	battle.reset_room()
	projectiles.clear()
	impacts.clear()
	hit_stop=0.0
	for m in enemies:m.body.free()
	enemies.clear()
	for corpse in fallen:corpse.body.free()
	fallen.clear()

func add_enemy(pos,kind,index,unit:Dictionary={}):
	var species=unit.get("species",Bestiary.BASE[kind])
	var combat_id="car/%d/%d"%[riding.id,index] if riding else "%d/%d/%d/%d"%[threats.phase,stop,area,index]
	var m={"combat_id":combat_id,"lunge":Vector3.ZERO,"returning":false,
		"hp":unit.get("hp",Bestiary.BOOK[species].hp),"casts":unit.get("casts",0),
		"side":1 if index%2 else -1,"index":index,"stun":0.0,"flash":0.0,
		"push":Vector3.ZERO,"windup":0.0,"cooldown":0.0,"aim":Vector3.ZERO}
	if not unit.is_empty():m.unit=unit
	set_enemy_form(m,species,pos)
	enemies.append(m)

# Reuse the live target and its combat_id on aggregation. A form change is
# neither a defeat nor a new spawn, including when the player revisits the room.
func set_enemy_form(m:Dictionary,species:String,pos:Vector3):
	if m.has("body"):m.body.free()
	m.species=species
	m.spec=Bestiary.BOOK[species]
	m.kind=m.spec.kind
	m.max_hp=m.spec.hp
	m.resists={"physical":m.spec.physical,"magic":m.spec.magic}
	m.windup_time=m.spec.windup
	m.body=art.junk(species,m.kind)
	m.body.position=pos
	m.body.scale=Vector3.ONE*[0.88,1.0,1.12][m.kind]
	m.sprite=m.body.get_node("Signal")
	m.sprite.face(player.position-pos)
	m.sprite.breath=fposmod(m.index*0.41,1.0)
	if m.has("unit"):
		m.unit.species=species
		m.unit.kind=m.kind
		m.unit.pos=pos

func spawn_roster(reinforce:=false):
	var units=threats.groups[stop][area]
	for i in units.size():
		var u=units[i]
		if u.hp<=0 or u.reserve!=reinforce:continue
		if reinforce:u.pos=encounter_position(u.pos)
		u.reserve=false
		add_enemy(u.pos,u.kind,i,u)

# Choose a nearby reachable entry, away from the player and fixtures.
# This changes the placement of two reserved units, never their count.
func encounter_position(fallback:Vector3) -> Vector3:
	var result=fallback
	var best=INF
	for cell in plan.cells:
		if not plan.cells[cell]:continue
		var point=Vector3(cell.x,0,cell.y)
		var d=point.distance_to(player.position)
		if d<5.5 or d>10.0 or plan.hall.lane_at(point):continue
		var score=absf(d-7.0)+point.distance_to(fallback)*0.09
		if score>=best or not plan.clear_path(player.position,point):continue
		if enemies.any(func(m):return m.body.position.distance_to(point)<3.0):continue
		if plan.spots.any(func(s):return s.pos.distance_to(point)<2.5):continue
		result=point
		best=score
	return result

func check_encounter():
	if area!=Rooms.HALL or rail.roles[stop]!=Rail.Role.BATTLE:return
	if enemies and player.position.distance_to(plan.spawn)<4.5:return
	var units=threats.groups[stop][area]
	if not units.any(func(u):return u.reserve):return
	spawn_roster(true)
	notify("闸机后传来脚步声 · 两只异常从暗处现身",3)

func check_phase():
	var next=mini(int(t/Rail.STAGE_TIME),2)
	if threats.phase==next:return
	threats.start(next)
	if not riding and area in threats.groups[stop]:
		stand()
		clear_mobs()
		spawn_roster()
		invuln=2.5
	notify(Threats.NAMES[next]+"  /  "+Threats.EVENTS[next],6)

func hit_feedback(m,dir,damage,school):
	var p=m.body
	var lethal=m.hp<=0
	impacts.append({"pos":p.position+Vector3.UP*2.25,"amount":damage,"school":school,"age":0.0,"kill":lethal})
	hit_stop=maxf(hit_stop,0.065 if lethal else 0.042)
	if lethal:return
	m.windup=0
	m.lunge=Vector3.ZERO
	m.returning=false
	m.stun=0.14 if m.kind==2 else 0.24
	m.flash=0.105
	m.push=dir*9.5 if m.kind==Bestiary.ENTITY else Vector3.ZERO
	m.sprite.pose("hurt",0.0)

func start_swing():
	hit=SWING_TIME
	winding=true

func attack():
	battle.hammer()
	if battle.swing_reach>0: sound.play("hit")

func defeat(m,event):
	enemies.erase(m)
	battle.monsters.dismiss(m.combat_id)
	if event.get("recovered",0)>0:passive_time=1.65
	if riding:
		if enemies.is_empty() and not riding.id in safe_cars:
			safe_cars.append(riding.id)
			gain_card("car/%d"%riding.id)
			notify("车厢安全 · 可使用整理台和座椅")
	elif m.has("unit") and threats.count(stop,area)==0:
		gain_card("clear/%d/%d/%d"%[threats.phase,stop,area])
		var slot=(stop+area+threats.phase)%Rules.SKILLS.size()
		var reward=battle.rules.award_chip(event.actor_id,Rules.SKILLS[slot],true)
		if reward.restored>0:
			passive_heal=reward.restored
			passive_time=1.65
		var extra=clear_relics(reward.coins>0)
		var chip=Rules.NAMES[slot]+("已满级 · 金币 +%d"%reward.coins if reward.coins else "升至 %d 级"%reward.level)
		if extra>0: chip+="  藏品 +%d 金币"%extra
		if threats.count(stop)==0:
			var healed=mini(max_hp-hp,20) if threats.phase==1 else 0
			hp+=healed
			notify(chip+"   /   全站已清空 · 长椅可用"+(" · 生命 +%d"%healed if healed else ""),4)
		else:notify(chip+"   /   本区安全 · 全站剩余 %d"%threats.count(stop),4)
	if enemies.is_empty():
		# A cleared room must be safe to wait in immediately.
		battle.bullets=battle.bullets.filter(func(b):return not b.hostile)
	for child in m.body.get_children():
		if child!=m.sprite:child.visible=false
	m.sprite.pose("fall",0.0)
	fallen.append({"body":m.body,"sprite":m.sprite,"age":0.0})

func clear_relics(duplicate_chip:bool) -> int:
	var owned=battle.local_actor.relics
	if owned.has("B2"):
		stamina=minf(100,stamina+Market.Effects.B2_STAMINA)
		tired=false
	var extra=0
	if owned.has("C1"):
		var cleared=owned.C1.get_or_add(stop,[])
		if area not in cleared:
			cleared.append(area)
			if cleared.size()==Market.Effects.C1_ZONES: extra+=Market.Effects.C1_COINS
	if owned.has("C5") and duplicate_chip and owned.C5.get(stop,-1)!=threats.phase:
		owned.C5[stop]=threats.phase
		extra+=Market.Effects.C5_BONUS
	coins+=extra
	return extra

func take_damage(source_id:String,amount:int,drain:=0) -> bool:
	var saved=false
	var owned=battle.local_actor.relics
	if hp>0 and amount>=hp and medkits>0 and owned.has("B5") and owned.B5.get("phase",-1)!=threats.phase:
		owned.B5.phase=threats.phase
		medkits-=1
		amount=maxi(0,hp-Market.Effects.B5_RETAIN)
		saved=true
		notify("急救包快拆扣  /  急救包 -1，保留 %d 点生命"%(hp-amount))
	battle.rules.hurt_actor(Battlefield.LOCAL_ID,source_id,amount,drain)
	return saved

func hurt_player(source_id,amount:int,drain:=0) -> bool:
	if invuln>0 or hp<=0:return false
	last_attacker=source_id
	var before=battle.local_actor.points
	var saved=take_damage(source_id,amount,drain)
	if not saved and battle.local_actor.points<before:notify("分诊铃 · 技力 −1",1.2)
	invuln=1.2
	sound.play("danger")
	if hp<=0:finish(false)
	return true

func walk_cell(v):
	var c=Vector2i(roundi(v.x),roundi(v.z))
	if plan.cells.get(c,false):return c
	for dx in range(-1,2):
		for dz in range(-1,2):
			var q=c+Vector2i(dx,dz)
			if plan.cells.get(q,false):return q
	return c

func fight(dt,simulated=null):
	for i in range(impacts.size()-1,-1,-1):
		impacts[i].age+=dt
		if impacts[i].age>0.56:impacts.remove_at(i)
	if hit_stop>0:
		hit_stop=maxf(0,hit_stop-dt)
		return
	var v = direction() if simulated==null else simulated
	battle.monsters.tick(dt)
	if hp<=0:return
	if v:facing = v
	stamina_tick(dt,v!=Vector3.ZERO,Input.is_physical_key_pressed(KEY_SHIFT))
	var pace=battle.monsters.player_rate(player.position)
	var velocity = dash_dir*19.0 if dash>0 else v*loadout.speed(6.5)*(1.62 if sprinting else 1.0)*pace
	var old_position=player.position
	player.position = plan.move_actor(player.position,velocity*dt,true)
	for i in range(fallen.size()-1,-1,-1):
		var corpse=fallen[i]
		corpse.age+=dt
		if corpse.age>=0.36:
			corpse.body.free()
			fallen.remove_at(i)
		else:corpse.sprite.pose("fall",corpse.age/0.36)
	hit=maxf(0,hit-dt)
	var held=Input.is_physical_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if not held:release_attack=false
	if simulated==null and dash<=0 and hit<=0 and held and not release_attack:
		battle.input("basic")
	var gun=battle.local_actor.weapon=="gun"
	var heading=battle.aim() if gun else facing
	driver.face(dash_dir if dash>0 else heading)
	if dash>0:driver.pose("dash",1.0-dash/0.16)
	elif gun:
		driver.hold_gun(player.position.distance_to(old_position),sprinting,battle.recoil,player.position-old_position)
	elif hit>0:
		# The strike cel is authored for 180 ms. Show it even when a slow
		# frame crosses the contact threshold and hit-stop will hold the pose.
		var elapsed=CONTACT if winding and hit<=SWING_TIME-CONTACT else SWING_TIME-hit
		driver.swing(elapsed/SWING_TIME,player.position.distance_to(old_position),sprinting)
	else:driver.move_feet(dt,player.position.distance_to(old_position),sprinting)
	driver.modulate=Color(1.0,0.60,0.52) if invuln>1.0 else Color.WHITE
	if winding and hit<=SWING_TIME-CONTACT:
		winding=false
		attack()
	swing.visible = not winding and hit>0.10 and battle.swing_reach>0
	if swing.visible:
		swing.scale = Vector3.ONE*(battle.swing_reach/2.75)*lerpf(0.55,1.0,clampf((SWING_TIME-CONTACT-hit)/0.14,0,1))
	if hit_stop>0:return
	battle.fly(dt)
	if hp<=0 or hit_stop>0:return
	var repath=t>=next_path
	if repath:next_path=t+0.24
	for m in enemies:
		var p = m.body
		var step=dt*battle.enemy_rate(p.position)
		m.cooldown=maxf(0,m.cooldown-step)
		m.flash=maxf(0,m.flash-dt)
		if m.stun>0:
			m.stun=maxf(0,m.stun-dt)
			p.position=plan.move_actor(p.position,m.push*dt)
			m.push=m.push.move_toward(Vector3.ZERO,50*dt)
			m.sprite.pose("hurt",1.0-m.stun/(0.14 if m.kind==2 else 0.24))
			if m.has("unit"):m.unit.pos=p.position
			continue
		var diff = player.position-p.position
		if not m.lunge.is_zero_approx():
			battle.monsters.lunge(m,step)
			if hp<=0:return
			continue
		if m.windup>0:
			m.windup=maxf(0,m.windup-step)
			m.sprite.pose("windup",1.0-m.windup/m.windup_time)
			if m.windup<=0:
				battle.monsters.release(m)
				if hp<=0:return
			continue
		var in_range=diff.length()<Bestiary.reach(m,powered) and plan.clear_path(p.position,player.position)
		if in_range and m.cooldown<=0:
			battle.monsters.begin(m,player.position)
			continue
		var recovery=m.spec.recovery-m.cooldown
		if recovery<0.28:
			m.sprite.pose("strike",recovery/0.28)
		if diff.length()<1.0 or (m.kind==2 and in_range):
			if recovery>=0.28:m.sprite.move_feet(step,0.0,false,true)
			continue
		var dir = diff.normalized()
		if area in Rooms.INTERIORS and diff.length()>1.4:
			if repath or not m.has("route"):
				m.route=route_grid.get_id_path(walk_cell(p.position),walk_cell(player.position))
				if m.route.size()>1:m.route.remove_at(0)
			while m.route.size()>0:
				var c=m.route[0]
				var offset=Vector3(c.x,0,c.y)-p.position
				if offset.length()>0.5:
					dir=offset.normalized()
					break
				m.route.remove_at(0)
		var speed = Bestiary.speed(m,heading,diff)*[1.0,1.1,1.25][threats.phase]*step
		var dest = plan.move_actor(p.position,dir*speed)
		if dest.distance_to(p.position)<speed*0.35:
			dest = plan.move_actor(p.position,dir.rotated(Vector3.UP,m.side*PI/2)*speed)
		if recovery>=0.28:
			m.sprite.face(dest-p.position)
			m.sprite.move_feet(dt,p.position.distance_to(dest),false,true)
		p.position = dest
		if m.has("unit"):m.unit.pos=dest

func update_world():
	if area in [Rooms.TUNNEL,Rooms.SIDE]:
		powered=false
		if area==Rooms.SIDE:
			for s in plan.spots:art.markers[s.id].visible=available(s)
		return
	if riding:
		if t>=riding.arrival+Rail.STEP:
			stop=riding.next
			if not stop in visited:visited.append(stop)
			riding=rail.service(stop,riding.line,riding.track,t)
		underway=t>=riding.arrival+Rail.DWELL
		powered=true
		for s in plan.spots:
			if s.id.begins_with("exit"):art.markers[s.id].visible=exit_open()
		return
	underway=false
	if area in Rail.PLATFORMS:
		for track in 2:
			var a=rail.service(stop,Rail.line_for(area),track,t)
			if a.arrival-t>Rail.PERIOD-Rail.DWELL-3.8:
				a=rail.service(stop,Rail.line_for(area),track,t-4)
			art.move_train(a,t)
	powered=threats.phase!=2 and rail.electricity(stop,t,Rail.line_for(area))
	if area==Rooms.HALL:plan.hall.set_gate_power(powered,player.position)
	for l in art.lamps:l.visible=powered
	for s in plan.spots:art.markers[s.id].visible=available(s)

# The camera turns freely. Only select a new row, never restart playback.
func sync_actors():
	var back=art.camera.global_basis.z
	var angle=atan2(back.x,back.z)
	driver.sync_view(angle)
	for id in ["contact","dealer"]:
		if not art.markers.has(id):continue
		var speaker=art.markers[id].get_node("Speaker")
		speaker.face(player.position-art.markers[id].position)
		speaker.pose("idle",fposmod(t*0.58,1.0))
		speaker.sync_view(angle)
	for m in enemies:m.sprite.sync_view(angle)
	for corpse in fallen:corpse.sprite.sync_view(angle)

func update_camera(blend):
	if area==Rooms.HALL:art.update_gates(plan.hall,player.position,enemies)
	var follow=player.position
	if area==Rooms.TUNNEL:follow=Vector3(player.position.x,0,player.position.z*0.86)
	if area in Rail.PLATFORMS:
		var weight=clampf((36-zoom)/18+absf(sin(yaw))*0.8,0.14,0.94)
		follow=Vector3(0,0,1.1)+player.position*weight
	elif area in Rooms.INTERIORS:
		# Near an edge, keep more of the usable floor in view even after rotating.
		var edge=Vector3(maxf(0,plan.bounds.x-zoom*0.3),0,maxf(0,plan.bounds.y-zoom*0.3))
		var beyond=follow-follow.clamp(-edge,edge)
		follow-=(beyond*0.84).limit_length(zoom*0.145)
	elif riding:follow=player.position*0.77
	focus=focus.lerp(follow,blend)
	var height=zoom*(0.90 if riding else 1.0)
	if art.camera.projection==Camera3D.PROJECTION_ORTHOGONAL:
		art.camera.size=lerpf(art.camera.size,height,blend)
	else:
		var fov_deg=rad_to_deg(2.0*atan(height/80.0))
		art.camera.fov=lerpf(art.camera.fov,fov_deg,blend)
	var center=focus+Vector3.UP*(2.35 if riding else 0.5)
	art.camera.position=center+Vector3(0,sin(TILT),cos(TILT)).rotated(Vector3.UP,yaw)*40
	art.camera.look_at(center)
	sync_actors()
	art.look.sync(art.camera)
	if riding:art.stage.get_node("Walls").sync(stop,riding,run_seed,t,art.camera.position.z)

func advance(dt):
	var resting=waiting>t
	if resting:
		dt=minf(dt,waiting-t)
		if not riding:dt=minf(dt,(threats.phase+1)*Rail.STAGE_TIME-t)
	t+=dt
	battle.advance(dt)
	if t>=Rail.LIMIT:
		t=Rail.LIMIT
		finish(false)
		return
	dash-=dt
	cool-=dt
	invuln-=dt
	msg_time-=dt
	found_card_time=maxf(0,found_card_time-dt)
	passive_time=maxf(0,passive_time-dt)
	check_phase()
	check_encounter()
	update_world()
	if resting:
		if waiting>t:driver.pose("sit",driver.breath)
		stamina_tick(dt,false,false)
		if waiting>0 and t>=waiting:
			stand()
			invuln=1
	else:fight(minf(dt,0.08))
	if area==Rooms.TUNNEL:tunnel.update(self,dt)
	update_camera(minf(dt*9,1))

func _process(dt):
	if test:return
	if capture:
		snapshot()
		return
	sync_mouse()
	if pause in ["intro","help"] or (pause=="prep" and dispatch.weapon==0):driver.move_feet(dt,0.0)
	if waiting>t:driver.breath=fposmod(driver.breath+dt*0.58,1.0)
	if pause=="":
		advance(minf(dt,0.08)*(240 if waiting>t else 1))
	hud.queue_redraw()

func snapshot():
	frames+=1
	if frames==1:
		t=13
		advance(0.01)
	if frames==6:pause="map"
	if frames==11:
		pause=""
		enter(1,2,0)
	if frames==17:
		enter(1,3,2)
	if frames==23:
		riding=rail.service(0,0,0,13)
		enter(0,4,0)
		advance(0.01)
	if frames in [5,10,16,22,28]:
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/shot%d.png"%frames))
	if frames==29:
		set_gear(["boots","coat","grip"])
		pause="pack"
	if frames==33:pause="wait";choices=[[180.0,"下一站 · 研究中心"]]
	if frames in [32,37]:
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/shot%d.png"%frames))
	if frames==38:
		pause=""
		waiting=0
		at_site("wait")
		if pause=="wait":wait_for(0)
		update_camera(1.0)
	if frames==43:
		stand()
		riding={}
		enter(1,0,Rooms.HALL)
		yaw=1.57
		
		update_camera(1.0)
	if frames in [42,47]:
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/shot%d.png"%frames))
	if frames==48:
		yaw=0.08
		t=105
		tunnel.begin(0,0,0)
		enter(0,Rooms.TUNNEL,0)
		tunnel.leap=0
		player.position=Vector3(0,0,-8.1)
		tunnel.update(self,0)
		update_camera(1)
	if frames==54:
		player.position=tunnel.doors[0].pos+Vector3(6,0,0)
		tunnel.update(self,0)
		update_camera(1)
	if frames==60:
		enter(1,0,Rooms.HALL)
		player.position=Vector3(0,0,3.5)
		enemies[0].body.position=Vector3(2,0,3.5)
		enemies[1].body.position=Vector3(-1.7,0,3.5)
		zoom=14.0
		facing=Vector3.RIGHT
		start_swing()
		fight(0.09)
		fight(0.091)
		fight(0.07)
		update_camera(1)
	if frames in [53,59,65]:
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/shot%d.png"%frames))
	if frames==66:
		facing=Vector3.BACK
		zoom=35.5
		yaw=0.10
		riding=rail.service(0,0,0,13)
		t=riding.arrival+Rail.DWELL+11.3
		enter(0,Rooms.CAR,0)
		hit_stop=0
	if frames==72:
		t+=5
		update_camera(1)
	if frames==78:
		yaw=PI
		player.position=Vector3(6,0,2.65)
		update_camera(1)
	if frames==84:
		riding={}
		yaw=0.10
		tunnel.begin(0,0,0)
		enter(0,Rooms.TUNNEL,0)
		player.position=tunnel.doors[1].pos
		interact()
		at_site("supply")
		update_camera(1)
	if frames in [71,77,83,89]:
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/shot%d.png"%frames))
	if frames==90:
		pause=""
		t=105.0
		yaw=PI
		riding=rail.service(0,0,0,13)
		enter(0,Rooms.CAR,0)
		player.position=Vector3.ZERO
		update_camera(1)
	if frames==95:
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/shot95.png"))
	if frames==96:
		riding={}
		t=0.0
		yaw=0.1
		enter(0,0,-1,0)
		show_intro()
	if frames==102:
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/shot102.png"))
		leave_intro()
	if frames==104:
		t=35.0
		zoom=24.0
		yaw=-0.4
		player.position=Vector3(-5,0,-3.1)
		update_world()
		update_camera(1)
	if frames==110:
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/shot110.png"))
	# Check the darkest gameplay phase, including every authored wing.
	if frames>=111 and frames<=146:
		if (frames-111)%6==0:
			t=2*Rail.STAGE_TIME+90
			check_phase()
			zoom=32.0
			yaw=0.19
			enter((frames-111)/6,Rooms.WING,Rooms.HALL) # A exits
			update_camera(1)
		if (frames-111)%6==5:
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/shot%d.png"%frames))
	# Two camera angles where the pillar glow and overhead light cone
	# previously became solid pink and cyan in the Compatibility renderer.
	if frames==147:
		t=191.0
		zoom=35.5
		threats.start(0)
		enter(1,0,Rooms.HALL)
		clear_test_room()
		clear_mobs()
		msg_time=0.0
		player.position=Vector3(8.64,0,0.08)
		yaw=deg_to_rad(-112.0)
		update_camera(1)
	if frames==151:
		player.position=Vector3(-8.85,0,0.1)
		yaw=deg_to_rad(140.0)
		update_camera(1)
	if frames in [150,154]:
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/shot%d.png"%frames))
	if frames==155:get_tree().quit()
	hud.queue_redraw()

func at_site(id):
	for s in plan.spots:
		if s.id==id:
			player.position=s.pos
			interact()
			return
	assert(false,"Missing "+id)

func test_wait(i):
	at_site("wait")
	assert(pause=="wait")
	wait_for(i)
	if waiting>t:assert(driver.action=="sit")
	while waiting>t:advance(0.25)
	assert(driver.action=="idle")

func test_exit():
	if t-riding.arrival<Rail.DOOR_TIME:advance(Rail.DOOR_TIME)
	at_site("exit0")
	assert(not riding and area in Rail.PLATFORMS)

func test_ride(track):
	var age=t-rail.service(stop,Rail.line_for(area),track,t).arrival
	if age>=0 and age<Rail.DOOR_TIME:advance(Rail.DOOR_TIME)
	player.position=Vector3(0,0,6.8 if track else -5)
	interact()
	assert(area==Rooms.CAR and riding.track==track)
	if enemies:
		at_site("wait")
		assert(pause=="")
		player.position=enemies[0].body.position
		attack()
		attack()
		assert(enemies.is_empty())

func clear_test_room():
	for unit in enemies.duplicate():
		if not is_instance_valid(unit.body):continue
		player.position=unit.body.position
		for i in 4:attack()
	assert(enemies.is_empty() and threats.count(stop,area)==0)

func test_concourses():
	for station in 6:
		for line in rail.lines_at(station):
			enter(station,Rooms.HALL,line)
			var floor_plan=plan.obstacles.duplicate(true)
			var stairs=art.markers["line"+str(line)]
			assert(plan.hall.zone(player.position)=="付费区")
			assert(player.position.is_equal_approx(stairs.position-stairs.basis.z*2.6))
			# Test the powered gate row and the two unrestricted public passages.
			plan.hall.set_gate_power(true,player.position)
			var gate=plan.hall.gate
			for side in [-1,1]:
				var probe=gate*Vector3(side*10,0,1)
				assert(plan.hall.paid_depth(plan.move_actor(probe,-gate.basis.z*1.52))>0)
				var frame=gate.translated_local(Vector3(side*3,0,0))
				var start=frame.origin-frame.basis.z*side*2
				probe=plan.move_actor(start,frame.basis.z*side*4,true)
				assert(probe.distance_to(frame.origin+frame.basis.z*side*2)<0.01)
				assert(plan.hall.paid_depth(plan.move_actor(probe,-frame.basis.z*side*4,true))*side>=0)
				art.update_gates(plan.hall,frame.origin+frame.basis.z*side,[])
				assert(art.gate_lanes[2+side].get_child(0).scale.x==1)
				art.update_gates(plan.hall,frame.origin-frame.basis.z*side,[])
				assert(art.gate_lanes[2+side].get_child(0).scale.x<0.1)
				frame=plan.hall.outbound if side<0 else plan.hall.entry_scan
				start=frame.origin-frame.basis.z*side*2
				probe=plan.move_actor(start,frame.basis.z*side*4,true)
				assert(probe.distance_to(frame.origin+frame.basis.z*side*2)<0.01)
				assert(plan.move_actor(probe,-frame.basis.z*side*4,true).distance_to(start)<0.01)
				art.update_gates(plan.hall,player.position,[])
				assert(art.gate_lanes[2+side].get_child(0).scale.x==1)
			for exit_id in Rooms.EXITS:
				var door=art.markers[exit_id]
				var return_point=door.position+door.basis.z*door.arrival_offset.y
				at_site(exit_id)
				assert(area==Rooms.EXITS[exit_id] and plan.constrain(player.position).is_equal_approx(player.position))
				assert(enemies.size()==threats.count(station,area))
				if station==2 and area==Rooms.ANNEX:assert(enemies.is_empty())
				at_site("hall")
				assert(area==Rooms.HALL and plan.hall.zone(player.position)=="非付费区")
				assert(player.position.is_equal_approx(return_point) and floor_plan==plan.obstacles)
			at_site("line"+str(line))
			assert(area==line)
	enter(1,Rooms.ANNEX,Rooms.HALL)
	at_site("archive")
	assert(1 in unlocked and pause=="note")
	pause=""
	at_site("hall")
	at_site("wing")
	assert(not art.markers.switch.visible)
	unlocked.clear()
	enter(2,Rooms.ANNEX,Rooms.HALL)
	hp=10
	at_site("stash")
	assert(medkits==1 and hp==max_hp)
	at_site("hall")
	at_site("wing_b")
	assert(not art.markers.stash.visible)
	searched_rooms.clear()
	medkits=0
	visited=[0]
	enter(0,0,-1)
	print("PASS both exits and paid transfers on all 8 platforms, scanner lanes, dash blocking, archive and refuge")

func run_test():
	var start_pos=player.position
	var start_clock=t
	show_intro()
	assert(pause=="intro" and art.trains[0].node.visible and not art.markers.hall.visible)
	var launch=InputEventKey.new()
	launch.pressed=true
	launch.keycode=KEY_ENTER
	_unhandled_input(launch)
	assert(pause=="prep" and t==start_clock and area==Rooms.ANNEX and stop==BASE_STATION)
	launch.keycode=KEY_ESCAPE
	_unhandled_input(launch)
	assert(pause=="intro" and t==start_clock)
	leave_intro()
	assert(player.position==start_pos and t==start_clock and pause=="")
	assert(art.markers.hall.visible and not art.trains[0].node.visible)
	assert(is_equal_approx(art.camera.fov,art.look.reflected_cam.fov))
	assert(is_equal_approx(art.camera.position.y,-art.look.reflected_cam.position.y))
	print("PASS title to gameplay, timetable, mirrored camera and live station fixtures")
	for surface in art.stage.find_children("*","MeshInstance3D",true,false):
		if surface.mesh is PlaneMesh and surface.material_override is StandardMaterial3D:
			var mat=surface.material_override
			if mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA:
				assert(mat.blend_mode==BaseMaterial3D.BLEND_MODE_MIX, str(surface.get_path()))
	print("PASS platform light and shadow decals use alpha blending")
	var sample=Rooms.new()
	for station in 6:
		for zone in [Rooms.HALL,Rooms.WING,Rooms.ANNEX]:
			var unique={}
			for seed_id in 12:
				sample.build(station,zone,2 if zone!=Rooms.HALL else rail.lines_at(station)[0],0,seed_id)
				assert(sample.connected() and sample.spawns.size()>=7)
				unique[hash(sample.obstacles)]=true
			assert(unique.size()>5)
			var previous=sample.obstacles.duplicate(true)
			sample.build(station,zone,2 if zone!=Rooms.HALL else rail.lines_at(station)[0],0,11)
			assert(previous==sample.obstacles)
	print("PASS 216 generated rooms, arrival clearance, reachability and replay")
	test_concourses()
	for station in 6:
		var n=0.0
		while n<Rail.LIMIT:
			var times=rail.trains(station,n)
			var windows=[]
			for a in times:
				var b=rail.service(a.next,a.line,a.track,a.arrival+Rail.STEP+0.01)
				assert(a.left>0 and a.id==b.id and absf(b.arrival-a.arrival-Rail.STEP)<0.01)
				assert(a.previous==rail.service(station,a.line,1-a.track,n).next)
				if not a.arrival in windows:windows.append(a.arrival)
			windows.sort()
			assert(windows.size()==2)
			assert(windows[1]-windows[0]-Rail.DWELL==150)
			n=windows[0]+Rail.DWELL+0.01
	print("PASS every boarding window at all stations: 150 seconds of exploration")
	test_sprites()
	test_edits_and_combat()
	stamina_tick(1,true,true)
	assert(stamina==84)
	try_dash()
	assert(stamina==58 and dash>0)
	fight(0.005,Vector3.ZERO)
	assert(driver.action=="dash")
	spend(58)
	cool=0
	dash=0
	try_dash()
	assert(dash==0)
	stamina_tick(6,false,false)
	assert(stamina==100 and not tired)
	t=13
	advance(0.01)
	assert(art.trains[0].node.visible and not art.trains[1].node.visible)
	at_site("wait")
	assert(pause=="")
	test_ride(0)
	assert(riding.next==1)
	hp=30
	at_site("pack")
	assert(pause=="pack")
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_1
	_unhandled_input(key)
	assert(hp==50)
	pause=""
	test_wait(0)
	assert(stop==1 and t==180)
	test_exit()
	clear_test_room()
	at_site("hall")
	assert(area==2)
	clear_test_room()
	at_site("gear")
	choose(0)
	at_site("wing")
	advance(20)
	assert(not powered and enemies.size()>0)
	clear_test_room()
	at_site("job")
	assert(not box)
	at_site("switch")
	at_site("job")
	assert(box)
	at_site("hall")
	at_site("line1")
	assert(area==1)
	at_site("wait")
	assert(pause=="")
	clear_test_room()
	assert(threats.count(stop)==threats.count(stop,Rooms.ANNEX) and threats.count(stop)>0)
	at_site("hall")
	at_site("wing_b")
	clear_test_room()
	at_site("hall")
	at_site("line1")
	assert(threats.count(stop)==0)
	test_wait(1)
	assert(t==348)
	test_ride(1)
	test_wait(0)
	assert(stop==4 and t==516)
	test_exit()
	clear_test_room()
	at_site("hall")
	clear_test_room()
	at_site("wing")
	clear_test_room()
	at_site("switch")
	at_site("job")
	assert(meds)
	at_site("hall")
	at_site("wing_b")
	clear_test_room()
	at_site("hall")
	at_site("line1")
	advance(13)
	test_wait(0)
	assert(t==684)
	test_ride(0)
	test_wait(0)
	assert(stop==1 and threats.phase==0)
	test_exit()
	assert(threats.count(stop)==0)
	clear_test_room()
	at_site("hall")
	clear_test_room()
	at_site("wing")
	clear_test_room()
	at_site("hall")
	assert(enemies.is_empty())
	at_site("line0")
	clear_test_room()
	test_wait(1)
	test_ride(1)
	test_wait(0)
	assert(stop==0)
	test_exit()
	player.position=Vector3(0,0,-5)
	drop_to_track()
	assert(area==Rooms.TUNNEL and tunnel.has_shelter())
	player.position=tunnel.doors[0].pos
	interact()
	assert(area==Rooms.SHELTER and stop==0)
	at_site("job")
	assert(pause=="win")
	print("PASS stamina, cabin, facilities, both lines, switches and victory")
	pause=""
	t=3590
	check_phase()
	enter(0,0,Rooms.HALL)
	clear_test_room()
	at_site("hall")
	clear_test_room()
	for exit_id in Rooms.EXITS:
		at_site(exit_id)
		clear_test_room()
		at_site("hall")
	at_site("line0")
	test_wait(0)
	assert(waiting==0 and t==3600 and threats.phase==2 and enemies.size()>0 and not powered)
	print("PASS interrupted platform wait and new phase")
	advance(Rail.LIMIT)
	assert(pause=="lose")
	print("PASS timeout")
	pause=""
	t=14
	safe_cars=[]
	riding=rail.service(0,0,0,t)
	for seed_value in 100:
		run_seed=seed_value
		enter(0,Rooms.CAR,0,0)
		if enemies:break
	assert(enemies.size()==1)
	at_site("pack")
	assert(pause=="")
	at_site("wait")
	assert(pause=="")
	player.position=enemies[0].body.position
	attack()
	attack()
	assert(enemies.is_empty())
	at_site("pack")
	assert(pause=="pack")
	key.keycode=KEY_2
	var previous_item=loadout.gear.back()
	_unhandled_input(key)
	assert(loadout.gear.back()!=previous_item)
	pause=""
	test_exit()
	test_ride(0)
	assert(enemies.is_empty())
	var saved_gear=loadout.gear.duplicate()
	set_gear(["boots","coat"])
	assert(max_hp==70 and is_equal_approx(loadout.speed(6.5),8.45))
	set_gear(["boots"])
	assert(max_hp==50 and hp<=50)
	set_gear(["coat"])
	hp=10
	Items.get_def("coat").on_equip(self)
	assert(hp==70)
	set_gear(["battery"])
	assert(loadout.has_ability("offline_power"))
	set_gear(saved_gear)
	print("PASS unsafe cabin, facility locks, clearing, equipment exchange and reboarding")
	test_tunnel()
	get_tree().quit()
func test_sprites():
	var original_yaw=yaw
	add_enemy(player.position+Vector3.RIGHT*2.1,1,0)
	var mob=enemies[0]
	mob.sprite.face(Vector3.BACK)
	for actor in [driver,mob.sprite]:
		assert(actor is Sprite3D and actor.vframes==8 and actor.clips.size()==6)
		for clip in actor.clips:
			actor.pose(clip,0.54)
			var frame_index=actor.column
			assert(actor.texture.get_height()==8*144)
			assert(actor.texture.get_width()==actor.hframes*176)
			for i in 8:
				yaw=-i*TAU/8.0
				update_camera(1.0)
				assert(actor.frame==i*actor.hframes+frame_index)
		actor.sync_view(0.0)
		actor.sync_view(PI/8+0.01)
		assert(actor.sector==0)
		actor.sync_view(PI/8+0.06)
		assert(actor.sector==7)
		actor.sync_view(PI/8-0.01)
		assert(actor.sector==7)
		actor.pose("idle",0.0)
	driver.move_feet(0.1,0.8)
	assert(driver.action=="walk" and driver.column==4)
	driver.move_feet(0.1,0.1,true)
	assert(driver.action=="run" and driver.column==4)
	yaw=original_yaw
	start_swing()
	for i in 5:fight(0.033,Vector3.ZERO)
	assert(mob.hp==20 and winding and driver.action=="attack")
	fight(0.02,Vector3.ZERO)
	assert(mob.hp==10 and not winding and mob.sprite.action=="hurt")
	var contact_frame=driver.frame
	fight(0.05,Vector3.ZERO)
	assert(driver.frame==contact_frame and mob.hp==10)
	for i in 12:fight(0.025,Vector3.ZERO)
	assert(mob.hp==10 and hit<=0.0)
	mob.body.position=player.position+Vector3.RIGHT*1.8
	attack()
	assert(enemies.is_empty() and fallen.size()==1 and mob.sprite.action=="fall")
	for i in 14:fight(0.04,Vector3.ZERO)
	assert(fallen.is_empty())
	killed-=1
	coins-=1
	driver.stride=0.0
	enter(0,0,-1)
	print("PASS 12 sprite clips, 8 camera directions, step continuity, impact timing and fall cleanup")

func test_edits_and_combat():
	var edited=Rooms.WINGS[1].instantiate()
	edited.shuffle_layout=false
	edited.get_node("Fixtures/Objective").position.x=16
	var rack=edited.get_node("Obstacles").get_child(0)
	rack.position.x=-17
	var trial=Rooms.new()
	trial.build(1,3,2,0,17,edited)
	assert(trial.spots.back().pos.x==16 and trial.obstacles[0][0]==-17)
	edited.free()
	print("PASS authored node transforms control interaction and collision")
	enter(1,0,-1)
	var m=enemies[0]
	m.body.position=Vector3(5,0,0)
	player.position=Vector3(7,0,0)
	attack()
	assert(m.hp==20 and impacts.is_empty())
	player.position=Vector3(3,0,0)
	attack()
	assert(m.hp==10 and m.flash>0 and m.stun>0 and impacts.size()==1)
	hit_stop=0
	fight(0.04)
	assert(m.body.position.x>5 and m.body.position.x<5.1)
	var mouse=InputEventMouseMotion.new()
	mouse.relative=Vector2(40,140)
	var old=yaw
	_unhandled_input(mouse)
	assert(yaw==old)
	var button=InputEventMouseButton.new()
	button.button_index=MOUSE_BUTTON_RIGHT
	button.pressed=true
	_unhandled_input(button)
	_unhandled_input(mouse)
	assert(yaw!=old)
	button.pressed=false
	_unhandled_input(button)
	var released=yaw
	_unhandled_input(mouse)
	assert(yaw==released)
	yaw=old
	enter(0,0,-1)
	print("PASS melee obstacle, impact, stun, recoil, horizontal mouse control")

func test_tunnel():
	riding={}
	set_gear([])
	hp=max_hp
	t=105.0
	check_phase()
	tunnel.begin(0,0,0)
	enter(0,Rooms.TUNNEL,0)
	# Four stairs, the shelter and 3–5 maintenance rooms.
	assert(tunnel.doors.size() in [8,9,10])
	var door=tunnel.doors[1]
	var saved=door.pos
	tunnel.leap=0
	player.position=Vector3(0,0,-8.3)
	var start_hp=hp
	tunnel.update(self,0)
	assert(art.trains[0].node.visible and hp==start_hp)
	player.position=Vector3(0,0,-3)
	tunnel.update(self,0)
	assert(hp==start_hp-20)
	t+=2.0
	tunnel.update(self,0)
	assert("通过中" in tunnel.warning and hp==start_hp-20)
	player.position=saved
	interact()
	assert(area==Rooms.SIDE)
	var stations=looted.duplicate()
	at_site("supply")
	var offer=cards[0].id
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_ESCAPE
	_unhandled_input(key)
	assert(pause=="" and not tunnel.searched.has(door.id))
	at_site("supply")
	assert(cards.size()==3 and cards[0].id==offer)
	key.keycode=KEY_2
	_unhandled_input(key)
	assert(tunnel.searched.has(door.id) and medkits==2)
	key.keycode=KEY_H
	_unhandled_input(key)
	_unhandled_input(key)
	assert(hp==max_hp and medkits==1)
	at_site("supply")
	assert(pause=="" and cards.is_empty())
	at_site("hall")
	assert(area==Rooms.TUNNEL and player.position.distance_to(saved)<0.01)
	var initial_cells=strikes
	var picked=0
	for i in [2,3]:
		player.position=tunnel.doors[i].pos
		interact()
		at_site("supply")
		if i==2:picked=cards[2].charges
		choose(2 if i==2 else 0)
		at_site("hall")
	assert(strikes==initial_cells+picked and loadout.gear.size()==1 and looted==stations)
	set_gear(loadout.unused_ids()+loadout.gear)
	var fallback=Items.cache_choices(loadout.unused_ids(),0)
	fallback[0].grant(self)
	assert(strikes==initial_cells+picked and medkits==2)
	set_gear(["hammer"])
	attack()
	assert(strikes==initial_cells+picked)
	add_enemy(player.position+Vector3.RIGHT,2,0)
	add_enemy(player.position+Vector3.LEFT,2,1)
	assert(battle.input("amplify"))
	fight(CONTACT+0.01,Vector3.ZERO)
	# 30 physical damage against 50% resistance still deals 20.
	assert(strikes==initial_cells+picked-1 and enemies[0].hp==20 and enemies[1].hp==20)
	clear_mobs()
	print("PASS supply choices, persistence, healing, full loadout and one charge per landed swing")
	set_gear([])
	player.position=Vector3(-tunnel.half+7,0,-8.3)
	hit_stop=0
	var elapsed=0.0
	while player.position.x<tunnel.half-2.5 and elapsed<200:
		fight(0.08,Vector3.RIGHT)
		t+=0.08
		elapsed+=0.08
		tunnel.update(self,0.08)
	var ride_time=Rail.STEP-Rail.DWELL
	assert(elapsed>ride_time and elapsed<=ride_time+30 and hp>0)
	print("PASS full tunnel walk, game seconds ",roundi(elapsed),", train ",ride_time)
	interact()
	assert(stop==1 and area==0)
	t=105
	player.position=Vector3(0,0,6.8)
	drop_to_track()
	assert(area==Rooms.TUNNEL and tunnel.doors[1].pos==saved)
	player.position=saved
	interact()
	assert(area==Rooms.SIDE and not art.markers.supply.visible)
	at_site("hall")
	print("PASS tunnel exits, train hazard, walking distance, sparse doors, persistent reward and reverse entry")
	test_windows(saved)

func test_car_doors(windows,station,service):
	var track=service.track
	var half=Rail.DOOR_TIME*0.5
	for pair in [[-0.01,0.0],[0.0,0.0],[half,0.5],[1.0,1.0],[Rail.DWELL-half,0.5],[Rail.DWELL,0.0]]:
		var age=pair[0]
		var now=service.arrival+age
		for camera_z in [-20,20]:
			windows.sync(station,service,run_seed,now,camera_z)
			for row in 2:
				assert(windows.doors[row].size()==3)
				for door in windows.doors[row]:
					var fraction=pair[1] if row==track else 0.0
					assert(is_equal_approx(door.opening,fraction))
					assert(door.cutaway==(door.global_position.z*camera_z>0))
					assert(door.get_node("Left").position.x==-door.get_node("Right").position.x)
					assert(door.get_node("Landing").visible==(fraction>0))
		assert(Rail.can_pass(age)==(pair[1]>=0.5))

func test_windows(saved):
	t=13
	riding=rail.service(0,0,0,t)
	enter(0,Rooms.CAR,0)
	var windows=art.stage.get_node("Walls")
	assert(windows.tube.doors[1].pos==saved)
	assert(windows.position_x==-tunnel.half)
	assert(exit_open() and art.markers["exit0"].visible)
	t=riding.arrival+Rail.DWELL-0.1
	update_world()
	update_camera(1)
	assert(not exit_open() and not art.markers["exit0"].visible)
	at_site("exit0")
	assert(area==Rooms.CAR and action()=="车门关闭中")
	t=riding.arrival+Rail.DWELL+75.0
	update_world()
	update_camera(1)
	assert(windows.position_x==0 and windows.side==-1 and not windows.oncoming.visible)
	yaw=PI
	update_camera(1)
	assert(windows.side==1 and windows.get_node("Lower/Windows").visible)
	assert(windows.oncoming.visible and windows.oncoming.position.x==0)
	t=riding.arrival+Rail.STEP
	update_world()
	update_camera(1)
	assert(stop==1 and windows.tube.home==1 and not underway)
	at_site("exit0")
	assert(area==Rooms.CAR and action()=="车门开启中")
	t+=Rail.DOOR_TIME
	update_world()
	update_camera(1)
	assert(exit_open() and windows.doors[0][1].opening>0.99)
	for line in 2:
		for station in rail.routes[line]:
			for track in 2:
				var service=rail.service(station,line,track,0)
				test_car_doors(windows,station,service)
				var start=service.arrival+Rail.DWELL
				var sign=1-2*track
				windows.sync(station,service,run_seed,start,20)
				var tube=windows.tube
				assert(windows.position_x==-sign*tube.half)
				assert((tube.left if track else tube.right)==service.next)
				assert(windows.stations[track].get_node("StationName0").text==Rail.NAMES[station])
				assert(windows.stations[1-track].get_node("StationName0").text==Rail.NAMES[service.next])
				windows.sync(station,service,run_seed,start+75,-20)
				assert(windows.position_x==0 and windows.side==1)
				windows.sync(station,service,run_seed,service.arrival+Rail.STEP,20)
				assert(windows.position_x==sign*tube.half)
				if tube.has_shelter():assert(tube.doors[1].pos==saved)
	print("PASS sliding doors, platform sides, window view for 16 directed journeys, rotating camera and route continuity")
