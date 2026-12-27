extends Control

const Radio = preload("res://ui/train_radio.gd")
const Rules = preload("res://combat/session.gd")
const Bestiary = preload("res://combat/bestiary.gd")
const ICE = Color("80e7ff")
const Rooms = preload("res://rooms.gd")
const Rail = preload("res://rail.gd")
const Items = preload("res://items.gd")
const BG = Color("0a1016ea")
const INK = Color("f6edde")
const DIM = Color("a0b3b6")
const AQUA = Color("7dd7bf")
const GOLD = Color("ffb551")
const RED = Color("ff7168")
const MONSTER_COLORS = [Color("dbbeff"),INK,ICE]
const SCHOOLS = {"physical":GOLD,"magic":ICE,"true":Color("e7a6ff")}
const WEAPON_ICONS = {
	"hammer":{"icon":preload("res://ui/weapons/hammer.svg"),"key":"1","tint":GOLD},
	"gun":{"icon":preload("res://ui/weapons/gun.svg"),"key":"2","tint":ICE},
}
const SKILL_ICONS = {
	"pulse":{"icon":preload("res://ui/skills/pulse.svg"),"key":"Q","tint":GOLD},
	"slow":{"icon":preload("res://ui/skills/slow.svg"),"key":"F","tint":ICE},
	"heal":{"icon":preload("res://ui/skills/heal.svg"),"key":"R","tint":AQUA},
}
var game
var diagram=preload("res://route_map.gd").new()
var store=preload("res://ui/market_view.gd").new()
const font = preload("res://fonts/fusion-pixel-12px-proportional-zh_hans.ttf")
var bold = FontVariation.new()
const SHADE=Color("080c12c9")
const BORDER=Color("56616388")

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bold.base_font = font
	bold.variation_embolden = 0.36
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func label(txt,x,y,s=20,c=INK,strong=false,center=false):
	var f = bold if strong else font
	var dx = f.get_string_size(str(txt),HORIZONTAL_ALIGNMENT_LEFT,-1,s).x*0.5 if center else 0
	draw_string(f,Vector2(roundf(x-dx),y),str(txt),HORIZONTAL_ALIGNMENT_LEFT,-1,s,c)

func mid(txt,x,y,s=20,c=INK,strong=false):
	label(txt,x,y,s,c,strong,true)

func key(txt,x,y,w=34):
	rect(x,y-23,w,29,Color("202a30cf"))
	rect(x,y+4,w,2,Color("75767095"))
	mid(txt,x+w*0.5,y-1,16,INK,true)

func _draw():
	draw_set_transform(Vector2.ZERO,0,size/Vector2(1440,810))
	var g = game
	texture_filter=TEXTURE_FILTER_NEAREST if g.pause in ["gear","shop","cards","bestiary"] else TEXTURE_FILTER_PARENT_NODE
	if g.pause in ["intro","prep","help","abandon"]:
		g.dispatch.draw(self)
		return
	if g.pause!="":
		rect(0,0,1440,810,Color("030c18df"))
		if g.pause=="note":archive_view()
		elif g.pause=="cards":g.armory.draw(self)
		elif g.pause=="bestiary":g.guide.draw(self)
		elif g.pause=="map":diagram.draw(self)
		elif g.pause in ["event","ending"]:event_view()
		elif g.pause=="module":module_view()
		elif g.pause=="gear":store.draw_box(self)
		elif g.pause=="shop":store.draw(self)
		elif g.pause=="pack" or g.pause=="wait":facility()
		else:end_view()
		return
	var combat_state = g.battle.state()
	battle_effects()
	if g.invuln>0.9 and not g.riding:
		draw_rect(Rect2(0,0,1440,810),Color(1,0.1,0.1,0.42),false,15)
	var aim = screen(g.player.position+Vector3.UP*2.73)
	draw_colored_polygon(PackedVector2Array([aim+Vector2(-8,-9),aim+Vector2(8,-9),aim]),GOLD)
	if g.area==Rooms.TUNNEL:tunnel_view()
	var hall_labels=[Rect2(15,592,363,198),Rect2(1146,416,275,388)]
	var hint=g.action()
	for s in g.plan.spots:
		if not g.available(s):continue
		if s.id.begins_with("wait") and g.waiting>g.t:continue
		if s.id.begins_with("exit") and not g.exit_open():continue
		var pos=screen(s.pos+Vector3.UP*(1.8 if s.id in ["wait","wait2","pack","gear","job","switch","note","stash","archive"] else 0.55))
		if s.id in ["shop","shop_alt","contact","dealer"]:pos=screen(g.art.markers[s.id].global_position+Vector3.UP*3.25)
		if pos.x<30 or pos.x>1410 or pos.y<125 or pos.y>740:continue
		if absf(pos.x-aim.x)<maxf(88,2100/g.zoom) and pos.y>aim.y-8 and pos.y<screen(g.player.position).y+28:
			pos.y=aim.y-21
		var title=s.title
		if s.id.begins_with("wait") and not g.riding and g.threats.count(g.stop)>0:title="长椅 · 未清空"
		if s.id.begins_with("exit"):title="下车 · "+Rail.NAMES[g.stop]
		var w=maxf(72,bold.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+24)
		if g.area in Rooms.INTERIORS and pos.x+w/2>1150 and pos.y>420:continue
		if s.id.begins_with("wait") and not g.riding and g.threats.count(g.stop)>0:
			# A locked bench is less urgent than an attack telegraph.
			if s.pos.distance_to(g.player.position)>7.5:continue
			var crowded=false
			for m in g.enemies:
				var enemy_pos=screen(m.body.position+Vector3.UP*(2.75*m.body.scale.x))
				if absf(pos.x-enemy_pos.x)<w/2+54 and absf(pos.y-enemy_pos.y)<54:
					crowded=true
					break
			if crowded:continue
		if g.area==Rooms.HALL:
			var label_box=Rect2(pos.x-w/2,pos.y-25,w,28)
			var start=label_box.position
			for offset in [0,-33,33,-66,66,-99,99]:
				label_box.position.y=start.y+offset
				if label_box.position.y<100 or label_box.end.y>677:continue
				if not hall_labels.any(func(other):return label_box.intersects(other.grow(2))):break
			pos.y=label_box.position.y+25
			hall_labels.append(label_box)
		rect(pos.x-w/2,pos.y-25,w,28,SHADE)
		rect(pos.x-w/2,pos.y-25,2,28,s.color)
		mid(title,pos.x,pos.y-5,16,s.color,true)
		if hint==title:hint=""
	if g.area in Rooms.INTERIORS:radar()
	if g.waiting>g.t:
		caption("等候中    "+Rail.duration(g.waiting-g.t),734,AQUA)
		clock_display()
		return
	combat()
	vitals(combat_state)
	context_info(hint)
	if g.battle.error_time>0:caption(g.battle.error_text,665,RED)
	clock_display()
	Radio.draw(self)
	if g.found_card_time>0:
		rect(22,85,276,60,SHADE)
		g.armory.draw_icon(self,g.found_card,Vector2(54,115),52)
		label(Rules.Program.CARDS[g.found_card].name+"  +1",92,112,19,ICE,true)
		label("K  装卡   /   持有 %d 张"%combat_state.inventory[g.found_card],92,135,15,DIM)
	if combat_state.weapon=="gun":
		var cursor=g.aim_cursor/get_viewport_rect().size*Vector2(1440,810)
		var gap=5.0+g.battle.recoil*13.0
		for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			draw_line(cursor+axis*(gap-1),cursor+axis*(gap+8),BG,4)
			draw_line(cursor+axis*gap,cursor+axis*(gap+7),ICE,2)
		draw_circle(cursor,2.6,BG)
		draw_circle(cursor,1.4,INK)

func clock_display():
	var tick=Vector2(49,48)
	rect(22,22,192,52,Color("080c12ee"))
	rect(22,22,3,52,GOLD)
	draw_arc(tick,10.5,0,TAU,36,GOLD,2,true)
	draw_line(tick,tick+Vector2(0,-7),GOLD,2,true)
	draw_line(tick,tick+Vector2(5,2),GOLD,2,true)
	label(Rail.clock(game.t),73,58,29,INK,true)

func caption(txt:String,y:float,color:Color=INK):
	var w=bold.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+36
	rect(roundf(720-w*0.5),y-24,w,36,SHADE)
	mid(txt,720,y+1,18,color,true)

func context_info(hint:String):
	var g=game
	var track=g.track_here()
	var toast_y=745
	if track>=0:
		# Station directions stay available where the corresponding train boards.
		var a=g.rail.service(g.stop,Rail.line_for(g.area),track,g.t)
		var line=Rail.CODES[a.line]+" 线"+("上轨" if track==0 else "下轨")
		var direction=Rail.NAMES[a.previous]+"  →  "+Rail.NAMES[g.stop]+"  →  "+Rail.NAMES[a.next]
		var verb="候车" if a.arrival>g.t else ("上车" if Rail.can_pass(g.t-a.arrival) else hint)
		caption(line+"     "+direction+"     "+verb,761,Rail.COLORS[a.line])
		toast_y=713
	else:
		if hint=="" and g.plan.hall:hint=g.plan.hall.lane_hint(g.player.position,g.facing)
		if hint!="":
			caption(hint,761)
			toast_y=713
	if g.msg_time>0:caption(g.message,toast_y,GOLD)

# One arc per usable point, with a dimmer sweep for the next timed recovery.
# The hit-powered module never banks time, so its empty arc stays empty.
func skill_dial(p,center:Vector2):
	draw_circle(center,56,Color("060d14ee"),true,-1,true)
	draw_arc(center,54,0,TAU,96,Color("72899a90"),1.3,true)
	var step=TAU/p.capacity
	for i in p.capacity:
		var a=-PI*0.5+step*i+0.065
		var b=a+step-0.13
		draw_arc(center,45,a,b,48,Color("2a424e"),9,true)
		if i<p.points:
			draw_arc(center,45,a,b,48,ICE,9,true)
		elif i==p.points and p.module!=4 and p.elapsed>0:
			var tip=lerpf(a,b,clampf(p.elapsed/p.interval,0.0,1.0))
			draw_arc(center,45,a,tip,48,Color("388fa9"),9,true)
			draw_line(center+Vector2.RIGHT.rotated(tip)*40,center+Vector2.RIGHT.rotated(tip)*50,INK,2,true)
	var value=str(p.points)
	mid(value,center.x,center.y+2,32,INK if p.points else DIM,true)
	mid("技力",center.x,center.y+23,15,ICE,true)

func action_icon(item,tile:Rect2,ready:bool,selected:=false,cd:=0.0,interval:=1.0):
	var tint:Color=item.tint if ready else Color("839299")
	var x=tile.position.x
	var y=tile.position.y
	var inset=Vector2(8,(tile.size.y-36)*0.5)
	draw_rect(tile,Color("0c1720"))
	draw_rect(tile,Color(tint,0.26 if selected else (0.13 if ready else 0.05)))
	draw_rect(tile,Color(tint,1.0 if selected else (0.58 if ready else 0.25)),false,2 if selected else 1)
	draw_texture_rect(item.icon,Rect2(tile.position+inset,Vector2(36,36)),false,tint)
	if cd>0:
		draw_rect(tile,Color("06101acc"))
		rect(x,tile.end.y-2,tile.size.x*(1.0-clampf(cd/interval,0.0,1.0)),2,item.tint)
		mid("%.1f"%maxf(cd,0.1),x+26,y+29,18,INK,true)
	# The equipped weapon has a solid keycap as well as a brighter frame.
	rect(tile.end.x-17,tile.end.y-17,17,17,tint if selected else Color("060d14"))
	mid(item.key,tile.end.x-8.5,tile.end.y-4,13,BG if selected else (INK if ready else DIM),true)

func vitals(p):
	var g=game
	var polygon=PackedVector2Array([
		Vector2(135,638),Vector2(357,638),Vector2(369,650),Vector2(369,783),
		Vector2(121,783),Vector2(80,742),Vector2(80,693)])
	draw_colored_polygon(polygon,Color("060e16ee"))
	skill_dial(p,Vector2(80,718))
	var left=151.0
	var width=201.0
	var gap=9.0
	var pitch=(width+gap)/Rules.SKILLS.size()
	for i in g.Crew.WEAPONS.size():
		var op=g.Crew.WEAPONS[i]
		var selected=p.weapon==op
		action_icon(WEAPON_ICONS[op],Rect2(left+i*pitch,648,pitch-gap,41),selected,selected)
	draw_circle(Vector2(305,660),7,GOLD)
	draw_circle(Vector2(305,660),4,Color("86521f"))
	label(str(g.coins),320,666,16,GOLD,true)
	if g.medkits>0:
		rect(299,679,12,4,AQUA)
		rect(303,675,4,12,AQUA)
		label(str(g.medkits),320,687,16,AQUA,true)
	# A continuous fill supports individual points. Keep the original ten-HP divisions.
	var bar_width=width-58
	rect(left,697,bar_width,10,Color("402f36"))
	rect(left,697,bar_width*g.hp/g.max_hp,10,RED)
	for mark in range(10,g.max_hp,10):
		rect(left+roundf(bar_width*mark/g.max_hp)-1,697,2,10,BG)
	mid("%d/%d"%[g.hp,g.max_hp],left+width-25,707,15,INK,true)
	rect(left,712,width,6,Color("30454c"))
	rect(left,712,width*g.stamina/100.0,6,GOLD if g.stamina<26 else AQUA)
	rect(left+width*0.26,712,2,6,BG)
	for i in Rules.SKILLS.size():
		var op=Rules.SKILLS[i]
		var ready=p.cd[op]<=0 and p.points>=Rules.COST[op] and (op!="heal" or p.hp<p.max_hp)
		action_icon(SKILL_ICONS[op],Rect2(left+i*pitch,726,pitch-gap,46),ready,false,p.cd[op],Rules.COOLDOWN[op])
	if g.passive_time>0 and p.member>=0:
		var role=g.Crew.ROLES[p.member]
		var reward="技力 +1" if p.member==g.Crew.Member.LIN else "生命 +%d"%g.passive_heal
		rect(144,600,216,32,SHADE)
		label(role.skill+"   "+reward,155,622,16,role.color,true)
	elif g.strikes>0:
		rect(144,600,147,32,SHADE)
		label("强击剩余  %d"%g.strikes,155,622,16,GOLD,true)
	else:
		var frame="hammer" if p.weapon=="hammer" else p.gun_frame
		rect(144,600,208,32,SHADE)
		label("K   装卡    /    "+Rules.Program.FRAMES[frame].name,155,622,16,ICE,true)

func ground_ring(pos,radius,color,alpha,width,clip_z:=INF):
	var outline=PackedVector2Array()
	for i in 49:
		var a=TAU*i/48.0
		var point=pos+Vector3(cos(a),0.05,sin(a))*radius
		point.z=minf(point.z,clip_z)
		outline.append(screen(point))
	draw_colored_polygon(outline,Color(color,alpha))
	draw_polyline(outline,color,width,true)

func warning_line(origin:Vector3,end:Vector3,progress:float):
	var a=screen(origin+Vector3.UP*0.1)
	var b=screen(end+Vector3.UP*0.1)
	if a.distance_squared_to(b)<1.0:return
	draw_line(a,b,Color(RED,0.28),9,true)
	draw_dashed_line(a,b,RED,2,9,true,true)
	draw_line(a,a.lerp(b,progress),RED,3,true)

func floor_mark(mark:Dictionary):
	var col={"copy":RED,"nursery":AQUA,"rime":ICE}[mark.type]
	var text={"copy":"复写","nursery":"喷灌","rime":"结霜"}[mark.type]
	ground_ring(mark.pos,mark.radius,col,0.19,2.0,Bestiary.CURTAIN_Z if mark.type=="rime" else INF)
	if mark.type=="rime":
		# The crystal arms stop at the doorway like the slow effect itself.
		for i in 12:
			var axis=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)
			var tip=mark.pos+axis*mark.radius*0.94
			if tip.z>=Bestiary.CURTAIN_Z:continue
			var root=tip-axis*(0.94 if i%2 else 0.55)
			draw_line(screen(root),screen(tip),Color(ICE,0.75),2,true)
			for side in [-1,1]:
				var branch=tip-axis*0.42+axis.rotated(Vector3.UP,side*0.93)*0.34
				if branch.z<Bestiary.CURTAIN_Z:
					draw_line(screen(tip-axis*0.42),screen(branch),Color(ICE,0.65),1.6,true)
	var pt=screen(mark.pos)
	rect(pt.x-42,pt.y+5,84,22,SHADE)
	rect(pt.x-42,pt.y+27,84*mark.time/mark.duration,2,col)
	mid("%s %.1f"%[text,mark.time],pt.x,pt.y+22,15,col,true)

func battle_effects():
	var g=game
	for zone in g.battle.fields.values():
		ground_ring(zone.pos,Rules.FIELD_RADIUS,Color(ICE,0.76),0.075,2.0)
		ground_ring(zone.pos,Rules.FIELD_RADIUS-0.18,Color(ICE,0.35),0,1.0)
		var pt=screen(zone.pos+Vector3.UP*0.1)
		mid("%.1f"%zone.time,pt.x,pt.y+21,16,ICE,true)
	for fx in g.battle.waves:
		var ratio=clampf(fx.age/0.38,0.01,1)
		var color={"pulse":GOLD,"heal":AQUA,"absorb":ICE,"chime":ICE,"splash":GOLD,"copy":RED}[fx.style]
		ground_ring(fx.pos,fx.radius*sqrt(ratio),Color(color,1-ratio),0.12*(1-ratio),4)
	for mark in g.battle.monsters.marks:floor_mark(mark)
	for m in g.enemies:
		if m.windup<=0:continue
		var k=1-m.windup/m.windup_time
		if m.kind==Bestiary.ENTITY:
			ground_ring(m.aim,m.spec.radius,RED,0.14,2.6)
			if m.species=="rime" and m.aim.z<Bestiary.CURTAIN_Z:
				ground_ring(m.aim,Bestiary.ICE_RADIUS,ICE,0.05,1.4,Bestiary.CURTAIN_Z)
		elif m.kind==Bestiary.ENERGY:
			for ray in m.rays:warning_line(m.body.position,ray.end,k)
		else:
			warning_line(m.body.position,m.aim,k)
			ground_ring(m.aim,Bestiary.LUNGE_RADIUS,RED,0.16,2.0)
	for b in g.battle.bullets:
		if b.delay>0:continue
		var col=RED if b.hostile else SCHOOLS[b.effect.school]
		var p=screen(g.Battlefield.tracer_point(b))
		var tail=screen(g.Battlefield.tracer_point(b,0.7 if b.hostile else 1.25))
		# A click may precede this frame's stride. Keep only the initial streak
		# attached to the visible barrel, never steer a round already in flight.
		if not b.hostile and b.travel<=1.25 and g.driver.action=="field":
			tail=screen(g.driver.muzzle_position())
		draw_line(p,tail,Color(col,0.42),10,true)
		draw_line(p,tail,col,4,true)
		draw_circle(p,6.0,col)
		draw_circle(p,3.0,INK)

func combat():
	var g=game
	for m in g.enemies:
		var pos=screen(m.body.position+Vector3.UP*(2.75*m.body.scale.x))
		if pos.y < -36 or pos.y>798 or pos.x<0 or pos.x>1440:continue
		pos.y=maxf(pos.y,111 if pos.x<274 else 42)
		var len_bar=26+roundi(0.9*m.max_hp)
		rect(pos.x-len_bar/2-2,pos.y-5,len_bar+4,11,BG)
		rect(pos.x-len_bar/2,pos.y-3,len_bar*float(m.hp)/m.max_hp,7,INK if m.flash>0 else RED)
		var tint=MONSTER_COLORS[m.kind]
		var title=m.spec.name
		if Bestiary.armor(m)>0:title+=" · 甲"
		if m.species=="shell":title+=" %d/2"%m.casts
		if m.windup>0:
			title="!  "+("回扑" if m.returning else m.spec.skill)+"  −"+str(m.spec.attack)
		var w=title.length()*15+14
		rect(pos.x-w/2,pos.y-30,w,23,SHADE)
		mid(title,pos.x,pos.y-12,15,RED if m.windup>0 else tint,true)
		if m.windup>0:
			rect(pos.x-len_bar/2,pos.y+6,len_bar*(1.0-m.windup/m.windup_time),3,RED)
		elif m.stun>0:
			rect(pos.x-len_bar/2,pos.y+6,len_bar*m.stun/0.24,3,GOLD)
	for effect in g.impacts:
		var p=screen(effect.pos)
		var fade=clampf((0.56-effect.age)*4,0,1)
		var txt="-"+str(effect.amount)+("  击倒 · 金币 +1" if effect.kill else "")
		var y=p.y-51-effect.age*90
		mid(txt,p.x+1,y+2,23,Color(BG,fade),true)
		mid(txt,p.x,y,23,Color(SCHOOLS[effect.school],fade),true)
		if effect.age<0.17:
			for i in 6:
				var d=Vector2.RIGHT.rotated(i*TAU/6+0.25)
				var origin=p+Vector2(0,29)+d*effect.age*230
				draw_line(origin,origin+d*12,GOLD,3,true)

func tunnel_view():
	var g=game
	var tube=g.tunnel
	var p=g.player.position
	var next=Vector2(cos(g.yaw),sin(g.yaw)*sin(g.TILT)).normalized()
	for side in [-1,1]:
		var edge=Vector2(720,416)+next*side*minf(588/maxf(0.01,absf(next.x)),205/maxf(0.01,absf(next.y)))
		var title=Rail.NAMES[tube.left if side<0 else tube.right]
		rect(edge.x-92,edge.y-18,184,36,BG)
		mid(title+" "+str(roundi(tube.half-side*p.x))+" m",edge.x,edge.y+6,17,INK,true)
		var apex=edge+next*side*104
		var r=next.orthogonal()
		draw_colored_polygon(PackedVector2Array([apex+next*side*10,apex+r*7,apex-r*7]),AQUA)
	for d in tube.doors:
		if (d.pos-p).length()>24:continue
		var v=screen(d.pos+Vector3.UP*2.55)
		if v.y<125 or v.y>714:continue
		rect(v.x-87,v.y-24,174,35,BG)
		mid(d.title+(" · 已搜" if tube.searched.has(d.id) else ""),v.x,v.y,18,GOLD if d.id=="shelter" else AQUA,true)
	if tube.warning!="":caption(tube.warning,122,RED)
	elif tube.has_shelter():
		var dist=p.x+tube.half-tube.SHELTER_DISTANCE
		caption("避难所   /   往"+Rail.NAMES[tube.left if dist>0 else tube.right]+"方向  "+str(roundi(absf(dist)))+" m  ·  上轨外侧",158,GOLD)

func screen(p):
	return game.art.camera.unproject_position(p)/get_viewport_rect().size*Vector2(1440,810)

func radar():
	var g=game
	var center=Vector2(1296,581)
	var scale=minf(4.6,81.0/g.plan.bounds.y)
	var b=g.plan.bounds*scale
	draw_rect(Rect2(center-b-Vector2(9,9),b*2+Vector2(18,18)),BG)
	if g.plan.hall:
		var hall=g.plan.hall
		# The exit and the scanner can be perpendicular to the gate bank.
		var axis=Vector2(hall.gate.basis.z.x,hall.gate.basis.z.z)
		var paid=hall.map_rect()
		draw_rect(Rect2(center+paid.position*scale,paid.size*scale),Color(GOLD,0.15))
		for lane in [hall.outbound,hall.entry_scan]:
			var p=center+Vector2(lane.origin.x,lane.origin.z)*scale
			var direction=Vector2(lane.basis.z.x,lane.basis.z.z)
			var color=AQUA if lane==hall.entry_scan else GOLD
			if lane==hall.outbound:direction=-direction
			var side=direction.orthogonal()*4
			draw_line(p-direction*5,p+direction*4,color,2)
			if hall.gates_powered:
				draw_colored_polygon(PackedVector2Array([p+direction*7,p+side,p-side]),color)
		for lane in g.art.gate_lanes:
			var p=center+Vector2(lane.global_position.x,lane.global_position.z)*scale
			draw_line(p-axis*3,p+axis*3,AQUA if lane.get_meta("entry") else GOLD,2)
	for wall in g.plan.walls:
		draw_rect(Rect2(center+(wall.position-wall.size)*scale,wall.size*scale*2),Color("4c6476"))
	for s in g.plan.spots:
		if not g.available(s):continue
		var pos=center+Vector2(s.pos.x,s.pos.z)*scale
		var tag={"line0":"03","line1":"02","line2":"01","shop_alt":"购","dealer":"商","contact":"谈","gear":"箱","shop":"购","note":"?","job":"★","switch":"!","hall":"厅","wing":"A","wing_b":"B","stash":"+","archive":"?"}[s.id]
		if s.id=="hall" and g.area==Rooms.SHELTER:tag="出"
		mid(tag,pos.x,pos.y+5,15,s.color,true)
	for m in g.enemies:
		draw_circle(center+Vector2(m.body.position.x,m.body.position.z)*scale,3,RED)
	var dot=center+Vector2(g.player.position.x,g.player.position.z)*scale
	var direction=Vector2.UP.rotated(-g.yaw)
	var right=direction.orthogonal()
	draw_colored_polygon(PackedVector2Array([dot+direction*13,dot+direction*5+right*4,dot+direction*5-right*4]),GOLD)
	draw_circle(dot,4,INK)
	if g.area==Rooms.HALL:
		rect(1173,675,246,112,BG)
		if g.plan.hall.gates_powered:
			label("出站",1191,755,14,GOLD,true)
			label("进站安检",1241,755,14,AQUA,true)
		else:
			label("断电 · 闸机全开",1191,755,15,AQUA,true)
		label("购  便利柜",1327,755,14,GOLD,true)
		for k in 2:
			var title=[Rooms.NAMES,Rooms.BRANCH_NAMES][k][g.stop]
			var count=g.threats.count(g.stop,[Rooms.WING,Rooms.ANNEX][k])
			var tint=g.art.markers[["wing","wing_b"][k]].tint
			label(["A","B"][k]+"  "+title,1191,699+28*k,17,tint,true)
			label("剩 %d"%count if count else "安全",1352,699+28*k,15,INK if count else AQUA)
		label(Rail.NAMES[g.stop]+"  /  "+g.plan.hall.zone(g.player.position),1191,779,15,DIM,true)
	else:
		rect(1164,675,264,32,BG)
		var legend="厅 返回    + 补给"
		if g.area==Rooms.ANNEX and g.stop==1:legend="厅 返回    ? 调查报告"
		if g.area==Rooms.SHELTER:legend="出 回隧道    ·    ★ 交药点"
		elif g.area==Rooms.WING and g.stop!=0:legend="厅 返回    ! 前置    ★ 目标" if g.stop in [1,4] else "厅 返回    ★ 目标"
		mid(legend,1296,697,15,INK,true)

func module_view():
	var p=game.battle.state()
	rect(277,137,886,535,BG)
	rect(277,137,886,4,ICE)
	label("技力回路",334,209,34,INK,true)
	label("当前  /  "+Rules.MODULES[p.module],897,206,19,ICE,true)
	label("选择一个回路。更换时保留点数，超出上限的部分和恢复进度会清除。",335,254,18,DIM)
	for i in Rules.MODULES.size():
		var selected=p.module==i
		var y=313+i*60
		rect(332,y-33,775,50,Color(ICE,0.12) if selected else Color("151f29"))
		if selected:rect(332,y-33,3,50,ICE)
		label("[%d]   "%(i+1)+Rules.MODULES[i],352,y,20,ICE if selected else INK,true)
		label(Rules.INFO[i],522,y,18,INK if selected else DIM)
	label("E / Esc  返回整理台",335,628,18,DIM)
	label("数字键 1 – 5  装配",924,628,18,GOLD,true)

func facility():
	var g=game
	rect(277,174,886,462,BG)
	if g.pause=="wait":
		label("车厢座椅" if g.riding else "月台长椅",337,253,34,AQUA,true)
		label("当前  "+g.rail.clock(g.t)+"     等候期间全网继续运行，按 E 可提前结束。",338,307,20,DIM)
		for i in g.choices.size():
			var a=g.choices[i]
			var delay=a[0]-g.t
			label("[%d]   "%(i+1)+a[1],341,391+77*i,24,INK,true)
			label(g.rail.clock(a[0]),724,391+77*i,23,AQUA)
			label("等 "+Rail.duration(delay) if delay>0 else "已到站",920,391+77*i,21,GOLD)
	else:
		label("车厢整理台",337,244,34,AQUA,true)
		label("随身装备    ·    已自动装备 %d 件"%g.loadout.gear.size(),338,296,19,DIM)
		for i in g.loadout.gear.size():
			var owned = Items.get_def(g.loadout.gear[i])
			label(owned.title+"   "+owned.desc,338,332+30*i,18)
		var p=g.battle.state()
		rect(734,276,1,204,BORDER)
		label("已装配技能    /    "+Rules.MODULES[p.module]+"回路",761,296,19,ICE,true)
		label("Q    震荡    ·    %d 级"%p.level.pulse,761,332,18,INK,true)
		label("半径 5.5 米，造成 %d 点法术伤害"%Rules.skill_power("pulse",p.level.pulse),761,357,16,DIM)
		label("F    缓滞场    ·    %d 级"%p.level.slow,761,393,18,INK,true)
		label("减速并消解敌弹，持续 %d 秒"%Rules.skill_power("slow",p.level.slow),761,418,16,DIM)
		label("R    应急修复    ·    %d 级"%p.level.heal,761,454,18,INK,true)
		label("消耗 2 点技力，恢复 %d 点生命"%Rules.skill_power("heal",p.level.heal),761,479,16,DIM)
		label("本车急救包已使用" if g.riding.id in g.serviced else "[1]   急救包  +%d 生命    /    每辆车限一次"%Items.CAR_HEAL,338,526,20,GOLD)
		if g.riding.id in g.traded:
			label("本车已交换过装备",338,557,18,DIM)
		elif g.loadout.can_swap():
			var replacement = Items.get_def(g.loadout.unused_ids()[0])
			label("[2]   用"+Items.get_def(g.loadout.gear.back()).title+"换取"+replacement.title+"   /   每车一次",338,557,18,AQUA)
		label("[3]   更换技力回路",761,605,19,ICE,true)
	if g.pause=="wait" and g.riding:label("[3]   查看行车图 · 规划换乘",338,476,20,ICE,true)
	if g.pause=="wait" and not g.riding:label("跨阶段会自动起身，新一阶段需要重新清场。",338,535,18,GOLD)
	label("E 或 Esc 返回",338,605,18,DIM)

func event_view():
	var g=game
	var ending=g.pause=="ending"
	var signal_call=g.rail.roles[g.stop]==Rail.Role.RADIO
	var title="最后一次呼叫" if ending else ("无人应答的频率" if signal_call else "站厅里的货箱")
	var speaker="避难所" if ending else ("守台人" if signal_call else "搬运工")
	var body="「这个频率还有人听着。要把避难所的位置发出去吗？」" if ending else (
		"「有人在隧道里求救。我腾不出手，你能把频率带给值班员吗？」" if signal_call else
		"「我得赶去下一个站。拿个急救包来换，这盒电芯就给你。」")
	var picks=["先给谭淼送药","交药后接通救援广播"] if ending else (
		["记下应答频率，带到避难所","收下守台人留下的两个急救包"] if signal_call else
		["交出 1 个急救包，换取 10 次强击","帮忙清点货箱，收下 3 枚金币"])
	rect(247,145,946,514,Color("0a131bf9"))
	rect(247,145,946,4,AQUA)
	label(Rail.NAMES[g.stop]+"    /    "+speaker,300,206,18,AQUA,true)
	label(title,299,273,35,INK,true)
	label(body,296,333,21,INK)
	for i in 2:
		var allowed=ending or signal_call or i==1 or g.medkits>0
		var y=417+i*78
		rect(299,y-40,839,63,Color("192932"))
		label("[%d]   "%(i+1)+picks[i],325,y,21,GOLD if allowed else DIM,true)
		if not allowed:label("急救包不足",986,y,18,RED)
	label("E / Esc    稍后决定",301,606,18,DIM)
	label("交药后本局结束" if ending else "只能选择一次",958,606,18,DIM)

func archive_view():
	var report=game.area==Rooms.ANNEX
	var note = game.REPORT if report else game.NOTES[game.stop]
	rect(237,131,966,548,BG)
	rect(237,131,966,5,AQUA)
	label("站 内 遗 留 物      /      "+Rail.NAMES[game.stop],299,211,18,AQUA,true)
	label(note[0],295,293,43,INK,true)
	var lines = note.slice(1)
	for i in 3:label(lines[i],300,367+i*49,22,INK)
	rect(300,516,828,1,Color("375361"))
	label("已取得冷库授权    ·    可直接到 A 口海洋实验室取箱" if report else "收集进度   %d / 6     ·     翻阅期间时间暂停"%game.found.size(),300,571,19,DIM)
	label("[ E ]    收起",300,630,24,GOLD,true)


func end_view():
	var win = game.pause=="win"
	mid("流 特 斯 地 铁    /    夜 班",720,222,21,AQUA)
	mid(("有人应答" if game.broadcast else "赶上了") if win else ("末班车已离开" if game.hp>0 else "倒在了站台上"),720,351,58,INK,true)
	mid(("谭淼服下了药。电台里，第二座避难所报出了坐标。" if game.broadcast else "谭淼睁开眼睛。「怎么了……到站了吗？」") if win else "灯灭了。远处传来列车驶离的声音。",720,419,24,GOLD)
	mid("%s     /     探访 %d 站     /     击倒 %d 个聚合体"%[game.rail.clock(game.t),game.visited.size(),game.killed],720,509,20,DIM)
	mid("[ R / Esc ]   返回主界面",720,606,24,AQUA,true)
