extends RefCounted
## A diagram is fitted to the current graph. A segment's shape is shared
## by both train markers and the track itself, including parallel tracks.
const Rail=preload("res://rail.gd")
const Rooms=preload("res://rooms.gd")
const PAPER=Color("0a121bfa")
const INK=Color("f1eee4")
const MUTED=Color("9fb4bd")
const GOLD=Color("ffbc62")
const AQUA=Color("80e7d4")
const RULE=Color("2b414d")
var points={}
var paths={}
var layout=-1
var slots=[]
var ui
var g

func prepare(net):
	layout=net.layout
	slots=net.slots.duplicate()
	var anchors=[Vector2(217,380),Vector2(826,380),Vector2(520,216),Vector2(520,324),Vector2(520,436),Vector2(520,544)]
	if layout==Rail.Layout.CORRIDOR:
		anchors=[Vector2(217,380),Vector2(826,380),Vector2(415,241),Vector2(625,241),Vector2(415,519),Vector2(625,519)]
	for i in 6:points[slots[i]]=anchors[i]
	paths.clear()
	for line in net.routes.size():
		var route=net.routes[line]
		for i in route.size():
			var a=route[i]
			var b=route[(i+1)%route.size()]
			var p=edge(line,slots.find(a),slots.find(b))
			paths[Vector3i(line,a,b)]=p
			var rev=p.duplicate()
			rev.reverse()
			paths[Vector3i(line,b,a)]=rev

func edge(line,i,j):
	if i>j:
		var result=edge(line,j,i)
		result.reverse()
		return result
	var a=points[slots[i]]
	var b=points[slots[j]]
	var path=PackedVector2Array([a])
	if layout==Rail.Layout.CORRIDOR:
		if i==0 and j==1:
			var off=-9 if line==0 else 9
			path.append(a+Vector2(25,off))
			path.append(b+Vector2(-25,off))
		elif i<2:
			path.append(Vector2(a.x+absf(b.y-a.y)*(1 if i==0 else -1),b.y))
	elif line==2:
		if i==0 and j==2:
			path.append(Vector2(217,262))
			path.append(Vector2(280,199))
			path.append(Vector2(491,199))
		elif i==0 and j==4:
			path.append(Vector2(276,380))
			path.append(Vector2(314,418))
			path.append(Vector2(491,418))
	elif i<2:
		var dir=1 if i==0 else -1
		if j in [2,5]:
			path.append(Vector2(a.x+dir*164,b.y))
		else:
			path.append(Vector2(a.x+dir*42,a.y+signf(b.y-a.y)*14))
			path.append(Vector2(a.x+dir*84,b.y))
	path.append(b)
	return path

func marker(path,progress,color,aboard):
	var length=0.0
	for i in range(1,path.size()):length+=path[i-1].distance_to(path[i])
	var left=lerpf(26,length-26,progress)
	for i in range(1,path.size()):
		var a=path[i-1]
		var b=path[i]
		var width=a.distance_to(b)
		if left>width:
			left-=width
			continue
		var dir=a.direction_to(b)
		var normal=dir.orthogonal()
		var pos=a+dir*left+normal*5
		if aboard:ui.draw_circle(pos,13,GOLD)
		ui.draw_circle(pos,9,PAPER)
		ui.draw_colored_polygon(PackedVector2Array([pos+dir*7,pos-dir*4+normal*5,pos-dir*4-normal*5]),INK if aboard else color)
		break

func draw(view):
	ui=view
	g=ui.game
	var net=g.rail
	if slots!=net.slots or layout!=net.layout:prepare(net)
	ui.rect(46,38,1348,734,PAPER)
	ui.rect(82,139,1276,1,RULE)
	ui.rect(978,162,1,435,RULE)
	ui.label("夜间行车图",88,105,37,INK,true)
	var remaining=(g.threats.phase+1)*Rail.STAGE_TIME-g.t
	ui.label(Rail.clock(g.t)+"   /   "+g.Threats.NAMES[g.threats.phase]+"   "+Rail.duration(remaining)+"  ·  暂停",321,102,19,AQUA,true)
	for i in net.routes.size():
		var x=726+i*118
		ui.rect(x,77,42,29,Rail.COLORS[i])
		ui.mid(Rail.CODES[i],x+21,99,19,PAPER,true)
		ui.label("环线",x+51,99,17,INK)
	ui.label("[ Tab ]  返回座椅" if g.seat_map else "[ Tab ]  返回",1193,101,18,MUTED)
	for line in net.routes.size():
		var path=net.routes[line]
		for i in path.size():
			var route=paths[Vector3i(line,path[i],path[(i+1)%path.size()])]
			ui.draw_polyline(route,Rail.COLORS[line],7,true)
	for train in net.positions(g.t):
		var path=paths[Vector3i(train.line,train.from_stop,train.next)]
		marker(path,train.progress,Rail.COLORS[train.line],g.riding.get("id",-1)==train.id)
	var focus=-1
	var mouse=ui.get_local_mouse_position()*Vector2(1440,810)/ui.size
	for i in 6:
		var station=slots[i]
		var p=points[station]
		var lines=net.lines_at(station)
		var current=station==g.stop and g.area not in [Rooms.TUNNEL,Rooms.SIDE] and not g.underway
		var anchor=p+Vector2(-69,1) if i==0 else (p+Vector2(69,1) if i==1 else p+Vector2(71,-36))
		if layout==Rail.Layout.CORRIDOR and i>=2:anchor=p+Vector2(0,-55 if i<4 else 50)
		var hover=p.distance_to(mouse)<22 or Rect2(anchor-Vector2(54,23),Vector2(108,50)).has_point(mouse)
		if hover:focus=station
		if current or hover:ui.draw_circle(p,21,GOLD if current else AQUA)
		ui.draw_circle(p,16 if lines.size()>1 else 12,PAPER)
		ui.draw_circle(p,12 if lines.size()>1 else 9,INK)
		ui.draw_circle(p,7 if lines.size()>1 else 5,GOLD if current else PAPER)
		if g.area in [Rooms.TUNNEL,Rooms.SIDE] and station in [g.tunnel.left,g.tunnel.right]:ui.draw_circle(p,5,AQUA)
		ui.mid(Rail.NAMES[station],anchor.x,anchor.y+1,20,GOLD if current else (AQUA if hover else INK),true)
		for k in lines.size():
			var x=anchor.x+(k-(lines.size()-1)/2.0)*29
			var color=Rail.COLORS[lines[k]]
			ui.rect(x-13,anchor.y+8,26,19,Color(color,0.17))
			ui.mid(Rail.CODES[lines[k]],x,anchor.y+23,14,color,true)
		if current:ui.mid("所在站",anchor.x,anchor.y-24,14,GOLD,true)
	station_panel(focus)
	ui.rect(83,613,1274,1,RULE)
	ui.label("救援入口",88,650,19,GOLD,true)
	ui.label(net.rescue_hint()+"  ·  G 入隧道，前行 92 米",195,650,16,INK,true)
	ui.label("■ 冷藏箱" if g.box else "□ 冷藏箱",680,650,16,AQUA if g.box else MUTED,true)
	ui.label("■ 急救药" if g.meds else "□ 急救药",792,650,16,AQUA if g.meds else MUTED,true)
	ui.label("通电" if g.powered else "断电",913,650,16,AQUA if g.powered else GOLD,true)
	ui.label("当前任务",88,684,17,MUTED,true)
	ui.label(g.objective(),195,684,17,INK)
	ui.label("已记下应答频率" if g.frequency else "午夜前交药",788,684,16,AQUA,true)
	var location=g.room_name()
	if g.riding:location+="    车内剩余 %d"%g.enemies.size()
	elif g.area not in [Rooms.SIDE,Rooms.TUNNEL,Rooms.SHELTER]:
		location+="   本区 %d / 全站 %d     "%[g.threats.count(g.stop,g.area),g.threats.count(g.stop)]
		location+=g.threats.summary(g.stop).replace("   ·   ","   ")
	ui.label("所在区域",88,718,17,MUTED,true)
	var location_size=16 if ui.font.get_string_size(location,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<778 else 14
	ui.label(location,195,718,location_size,INK)
	var actor=g.battle.local_actor
	var stats="技力 %d / %d  ·  %s    "%[actor.points,actor.capacity,g.Rules.MODULES[actor.module]]
	for i in g.Rules.SKILLS.size():
		var op=g.Rules.SKILLS[i]
		stats+="    %s  %d 级 / %d 点"%[g.Rules.NAMES[i],actor.level[op],g.Rules.COST[op]]
	ui.label("战斗状态",88,751,17,MUTED,true)
	ui.label(stats,195,751,16,INK)
	ui.label("夜班编号   "+str(g.run_seed),1008,657,16,MUTED)
	var member=g.battle.local_actor.member
	if member>=0:
		var role=g.Crew.ROLES[member]
		var role_title=role.name+"   /   "+role.skill
		if member==g.Crew.Member.LIN:role_title+="     击倒 %d / 2"%(actor.kills%2)
		ui.label(role_title,1008,691,17,role.color,true)
		ui.label(role.description,1008,717,16,INK)
	ui.label("[ B ]  返回主界面",1008,747,16,MUTED)
	ui.label("[ N ]  夜班图鉴",1200,747,16,AQUA,true)
	ui=null
	g=null

func station_panel(focus):
	var net=g.rail
	var station=g.stop if focus<0 else focus
	var along=focus<0 and g.area in [Rooms.TUNNEL,Rooms.SIDE]
	var ride=focus<0 and g.underway
	ui.label("区间步道" if along else ("列车行驶中" if ride else Rail.NAMES[station]),1009,202,28,INK,true)
	ui.label("区间距离" if along else ("下一站" if ride else "到站 / 关门"),1251,200,16,MUTED)
	ui.rect(1008,222,349,1,RULE)
	if along:
		var loc=g.player.position if g.area==Rooms.TUNNEL else g.tunnel.returning
		ui.label(g.tunnel.ends(loc),1009,273,17,AQUA)
	else:
		var services=[g.riding] if ride else net.trains(station,g.t)
		for i in services.size():
			var trip=services[i]
			var y=259+38*i
			var col=Rail.COLORS[trip.line]
			ui.label("%d  %s轨"%[trip.id,"上" if trip.track==0 else "下"],1009,y,17,col,true)
			ui.label("往 "+Rail.NAMES[trip.next],1111,y,17,INK)
			var open=trip.arrival<=g.t and not ride
			var due=trip.arrival+(Rail.STEP if ride else (Rail.DWELL if open else 0.0))
			ui.label(("关 " if open else "到 ")+Rail.duration(due-g.t),1265,y,16,GOLD if open else MUTED,true)
	var hint=g.station_hint(station)
	if hint!="":ui.label(hint,1009,493,17,AQUA,true)
	ui.rect(1008,510,349,1,RULE)
	ui.label("装备    %d    /    线索    %d"%[g.loadout.gear.size(),g.found.size()],1009,541,16,MUTED)
	var names=PackedStringArray()
	for id in g.loadout.gear:names.append(ui.Items.get_def(id).title)
	for row in 2:ui.label("   ".join(names.slice(row*3,row*3+3)),1009,568+24*row,16,INK)
