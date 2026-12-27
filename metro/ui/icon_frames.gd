extends RefCounted
## 64 px cells in frames.png, from left to right. Equipment has no frame.
enum { CARD, MEDAL, SUPPLY }
const ATLAS=preload("res://ui/shop/frames.png")
const ART_SIDE=[38,42,38]
const ART_CENTER=[Vector2(32,32),Vector2(32,32),Vector2(32,37)]
# Bottom-right marker, in the same 64 px grid as the case.
const UP_ARROW=[Rect2(55,45,2,2),Rect2(53,47,6,2),Rect2(51,49,10,2),
	Rect2(49,51,14,2),Rect2(53,53,6,6)]

static func draw(view,frame:int,texture:Texture2D,center:Vector2,side:float,region:=Rect2(),enhanced:=false):
	var size=Vector2.ONE*roundf(side)
	var origin=(center-size/2).round()
	view.draw_texture_rect_region(ATLAS,Rect2(origin,size),Rect2(frame*64,0,64,64))
	var scale=size.x/64.0
	var art_size=Vector2.ONE*roundf(ART_SIDE[frame]*scale)
	var art_center:Vector2=origin+ART_CENTER[frame]*scale
	var dest=Rect2((art_center-art_size/2).round(),art_size)
	if region.has_area(): view.draw_texture_rect_region(texture,dest,region)
	else: view.draw_texture_rect(texture,dest,false)
	if enhanced and frame==SUPPLY:
		for outline in [1,0]:
			var ink=Color("0a1016") if outline else Color("ffcb50")
			for row in UP_ARROW:
				var rect:Rect2=row.grow(outline)
				var start=(rect.position*scale).round()
				var end=(rect.end*scale).round()
				view.draw_rect(Rect2(origin+start,end-start),ink)
