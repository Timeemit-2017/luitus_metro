extends RefCounted
## Read the current timetable window, not a queue of past arrivals. Pausing,
## jumping to the next train and entering a new room all use the same clock.
const Rail = preload("res://rail.gd")
const Rooms = preload("res://rooms.gd")
const LEAD = 10.0
const ARRIVAL_HOLD = 5.0
const CLOSING = 4.0

static func station_window(age:float) -> Array:
	if age>=-LEAD and age<-LEAD+5.0:return ["即将进站",-LEAD,-LEAD+5.0]
	if age>=-2.0 and age<ARRIVAL_HOLD:return ["正在进站" if age<0 else "已到站",-2.0,ARRIVAL_HOLD]
	if age>=Rail.DWELL-CLOSING and age<Rail.DWELL:return ["即将关门",Rail.DWELL-CLOSING,Rail.DWELL]
	return []

static func car_window(age:float,stop:int,dest:int) -> Array:
	if age>=0 and age<ARRIVAL_HOLD:return [Rail.NAMES[stop]+"站到了，请下车",0.0,ARRIVAL_HOLD]
	if age>=Rail.DWELL-CLOSING and age<Rail.DWELL:return ["车门即将关闭",Rail.DWELL-CLOSING,Rail.DWELL+5.0]
	if age>=Rail.DWELL and age<Rail.DWELL+5.0:return ["下一站  "+Rail.NAMES[dest],Rail.DWELL-CLOSING,Rail.DWELL+5.0]
	if age>=Rail.STEP-LEAD and age<Rail.STEP:return ["即将抵达  "+Rail.NAMES[dest],Rail.STEP-LEAD,Rail.STEP]
	return []

static func current(g) -> Array:
	if g.pause!="" or g.waiting>g.t:return []
	var car=not g.riding.is_empty()
	if not car and g.area not in Rail.PLATFORMS and g.area not in [Rooms.HALL,Rooms.WING,Rooms.ANNEX]:return []
	var trips=[g.riding] if car else g.rail.trains(g.stop,g.t,Rail.line_for(g.area))
	var rows=[]
	for a in trips:
		var age=g.t-a.arrival
		var window=car_window(age,g.stop,a.next) if car else station_window(age)
		if window.is_empty():continue
		var text="%d 次    "%a.id
		if not car:text+=("上轨" if a.track==0 else "下轨")+"    往 "+Rail.NAMES[a.next]+"    "
		rows.append({"line":a.line,"id":a.id,"text":text+window[0],
			"progress":inverse_lerp(window[1],window[2],age)})
	return rows

static func draw(ui):
	var g=ui.game
	var rows=current(g)
	if rows.is_empty():return
	var title="车厢广播" if g.riding else "车站广播"
	var width=0.0
	for row in rows:
		width=maxf(width,ui.bold.get_string_size(row.text,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x)
	width=ceilf(width)+261
	var left=roundf(720-width*0.5)
	var height=24+36*rows.size()
	var y=22.0+height*0.5
	ui.rect(left,22,width,height,Color("070e15f2"))
	ui.rect(left,22,3,height,ui.GOLD)
	ui.rect(left,22+height-2,width,2,ui.BORDER)
	ui.rect(left,22+height-2,width*(1.0-rows[0].progress),2,ui.GOLD)
	# Live radio waveform, driven by game time so pausing also freezes the signal.
	for i in 7:
		var h=3+absf(sin(i*1.35+g.t*7))*(11-absf(i-3)*2.8)
		ui.rect(left+20+i*5,y-h,3,2*h,ui.GOLD)
	ui.label(title,left+65,y+6,17,ui.GOLD,true)
	ui.rect(left+150,34,1,height-24,ui.BORDER)
	for i in rows.size():
		var row=rows[i]
		var cy=52+36*i
		ui.rect(left+166,cy-13,61,26,Rail.COLORS[row.line])
		ui.mid(Rail.CODES[row.line]+" 线",left+196,cy+6,16,ui.BG,true)
		ui.label(row.text,left+241,cy+7,20,ui.INK,true)
