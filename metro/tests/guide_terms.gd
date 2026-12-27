extends "res://tests/field_guide.gd"
## godot --headless --quit-after 300 --script res://tests/guide_terms.gd
const Terms=preload("res://ui/guide_terms.gd")

func redraw():
	g.hud.queue_redraw()
	await process_frame
	await process_frame

func fits(font:Font,body:String,size:int,rows:int,width:=506):
	var runs=book.pages.links.layout(font,body,size,width)
	assert(not runs.is_empty() and runs.back().line<rows,body)
	for run in runs:
		assert(run.x+run.width<=width,body)

func text_bounds():
	var regular=g.hud.font
	var strong=g.hud.bold
	for item in book.Bestiary.BOOK.values():
		fits(regular,item.tell,19,3)
		fits(strong,item.counter,19,3)
	for card in Program.CARDS.values():
		fits(regular,card.get("guide",card.tip+"。"),20,2)
		assert(regular.get_string_size(card.tip,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x<=420,card.tip)
	for hint in book.pages.TIPS.values():fits(regular,hint,20,3)
	for key in book.pages.relics:
		fits(regular,book.pages.relics[key].tip,20,4)
		fits(regular,Catalog.HINTS[key],20,3)
	for item in Terms.BOOK.values():
		assert(regular.get_string_size(item.brief,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x<=506,item.brief)
		assert(regular.get_multiline_string_size(item.brief,HORIZONTAL_ALIGNMENT_CENTER,140,14).y<=regular.get_height(14)*2+1,item.brief)
		for body in [item.rule,item.example]:
			assert(regular.get_multiline_string_size(body,HORIZONTAL_ALIGNMENT_LEFT,506,20).y<=regular.get_height(20)*4+1,body)
	print("PASS all guide text within detail and card bounds")

func check_symbols(key:String) -> Array:
	var card=Program.CARDS[key]
	var expected=[]
	if card.type==Program.VERB:expected.append("技力")
	if card.get("for","")!="gun":expected.append("维修锤")
	if card.get("for","")!="hammer":expected.append_array(["力场枪","道岔枪"])
	var icons=book.pages.links.targets.filter(func(hit):return hit.get("icon",false))
	assert(icons.map(func(hit):return hit.key)==expected,key)
	return icons

func check_links():
	var seen={}
	var followed={}
	var links=book.pages.links
	for category in 3:
		press(KEY_1+category)
		for i in book.entries.size():
			book.select(i)
			await redraw()
			assert(not links.targets.is_empty(),str(book.entries[i]))
			for target in links.targets:
				assert(book.Pages.DETAIL.encloses(target.rect))
				assert(links.at(target.rect.get_center())==target.key)
				assert(not Terms.BOOK[target.key].brief.is_empty())
				seen[target.key]=true
			var first=links.targets.front()
			if category==book.CARDS:
				for icon in check_symbols(book.entries[i]):
					if followed.has(icon.key):continue
					followed[icon.key]=true
					first=icon
					break
			mouse(first.rect,0)
			assert(book.tab==category and book.cursor==i and links.at(links.pointer)==first.key)
			mouse(book.row(i),MOUSE_BUTTON_WHEEL_DOWN)
			var scroll=book.scroll_row
			mouse(first.rect)
			assert(book.tab==book.DOCS and book.entries[book.cursor]==first.key and book.is_visible(book.cursor))
			assert(links.targets.is_empty())
			press(KEY_ENTER)
			assert(g.pause=="bestiary")
			if i%2==0:press(KEY_ESCAPE)
			else:mouse(book.BACK)
			assert(book.tab==category and book.cursor==i and book.scroll_row==scroll)
	assert(followed.size()==4)
	assert(g.hud.WEAPON_ICONS.gun.icon!=g.hud.WEAPON_ICONS["switch"].icon)
	print("PASS cost and weapon icons for every card, all four document destinations and return")
	for term in ["物理伤害","法术伤害","条件","谓词","定语","真实伤害","固定减伤","增幅槽","强击电芯","支路","汇合","条件循环"]:
		assert(seen.has(term),term)
	print("PASS links on 61 entries, hover, click, trial guard, return to selection and scroll, ",seen.size()," linked terms")

func run():
	g=Night.instantiate()
	root.add_child(g)
	g.set_process(false)
	g.setup_run(0)
	book=g.guide
	press(KEY_N)
	text_bounds()
	await check_links()
	press(KEY_4)
	book.select(0)
	var top=book.row(0)
	for step in book.max_scroll():mouse(top,MOUSE_BUTTON_WHEEL_DOWN)
	assert(book.cursor==0 and not book.is_visible(0))
	mouse(top)
	assert(book.cursor==book.max_scroll()*book.COLUMNS and book.row(book.cursor)==top)
	press(KEY_ESCAPE)
	assert(g.pause=="intro")
	press(KEY_ENTER)
	press(KEY_ENTER)
	var state=g.battle.state()
	press(KEY_N)
	press(KEY_2)
	await redraw()
	mouse(book.pages.links.targets.front().rect)
	assert(book.tab==book.DOCS)
	press(KEY_N)
	assert(g.pause=="" and g.t==0.0 and state==g.battle.state())
	print("PASS direct glossary, independent wheel and frozen night state")
	g.free()
	quit()
