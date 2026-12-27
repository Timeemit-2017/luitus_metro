extends RefCounted
## One layout for painting, hovering and clicking in the HUD's 1440 x 810 space.
const Terms=preload("res://ui/guide_terms.gd")
const ALIASES={"护甲":"固定减伤","电芯":"强击电芯"}
const LINK=Color("80e7ff")
const PUNCTUATION="，。！？、：）」%"
var tokens=RegEx.new()
var cache={}
var targets=[]
var pointer=Vector2(-1,-1)

func _init():
	var words=Terms.BOOK.keys()+ALIASES.keys()
	words.sort_custom(func(a,b):return a.length()>b.length())
	# Never break a link or split a decimal across two lines.
	tokens.compile("|".join(words)+r"|[0-9]+(?:\.[0-9]+)?[%°]?|.")

func at(pos:Vector2) -> String:
	for target in targets:
		if target.rect.has_point(pos):return target.key
	return ""

func layout(font:Font,body:String,size:int,width:int) -> Array:
	var cache_key=[font.get_instance_id(),body,size,width]
	if cache.has(cache_key):return cache[cache_key]
	var runs=[]
	var x=0.0
	var line=0
	for part in tokens.search_all(body):
		var word=part.get_string()
		var key=word if Terms.BOOK.has(word) else ALIASES.get(word,"")
		var w=font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		var after=body.substr(part.get_end(),1)
		var reserve=font.get_string_size(after,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x if after!="" and after in PUNCTUATION else 0.0
		if x>0 and x+w+reserve>width:
			line+=1
			x=0.0
		if word==" " and x==0:continue
		if key=="" and not runs.is_empty() and runs.back().key=="" and runs.back().line==line:
			runs.back().text+=word
			runs.back().width+=w
		else:
			runs.append({"text":word,"key":key,"line":line,"x":x,"width":w})
		x+=w
	cache[cache_key]=runs
	return runs

func write(ui,body:String,x:int,y:int,size:int,color:Color,strong:=false,width:=506) -> int:
	var font:Font=ui.bold if strong else ui.font
	var runs=layout(font,body,size,width)
	for run in runs:
		var left=x+run.x
		var baseline=y+run.line*(size+7)
		var ink=color
		if run.key!="":
			var box=Rect2(left,baseline-size,run.width,size+6)
			targets.append({"key":run.key,"rect":box})
			var hovered=box.has_point(pointer)
			ink=ui.GOLD if hovered else LINK
			ui.rect(left,baseline+4,run.width,2 if hovered else 1,ink)
		ui.label(run.text,left,baseline,size,ink,strong)
	return 0 if runs.is_empty() else runs.back().line+1

func tooltip(ui):
	var key=at(pointer)
	if key=="":return
	var brief=Terms.BOOK[key].brief
	var w=maxf(310,ui.font.get_string_size(brief,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+36)
	var x=clampf(pointer.x+15,64,1376-w)
	var y=pointer.y-110 if pointer.y>240 else pointer.y+28
	ui.rect(x+5,y+6,w,84,Color("00000075"))
	ui.rect(x,y,w,84,LINK)
	ui.rect(x+1,y+1,w-2,82,Color("0b1b26"))
	ui.label(key,x+16,y+31,20,LINK,true)
	ui.label("点击查看文档",x+w-113,y+30,15,ui.GOLD)
	ui.label(brief,x+16,y+64,18,ui.INK)
