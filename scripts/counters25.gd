extends RefCounted
## High-resolution vector badges are rasterized once, not every physics tick.
const ART:=[
	'<ellipse cx="32" cy="35" rx="26" ry="26" fill="#b66823" stroke="#573f26" stroke-width="2"/><circle cx="32" cy="30" r="26" fill="#ffd561" stroke="#79502b" stroke-width="2"/><circle cx="32" cy="30" r="20" fill="#ed962d"/><circle cx="32" cy="32" r="19" fill="#ffb534"/><path d="M32 14l5 10 11 2-8 8 2 11-10-6-10 6 2-11-8-8 11-2z" fill="#ffe997" stroke="#d6892a" stroke-width="1.8"/><path d="M11 24q4-14 19-16" stroke="#fffacc" stroke-width="4" fill="none" stroke-linecap="round"/>',
	'<path d="M3 25L16 8h32l13 17L32 58z" fill="#13a2ad" stroke="#143f51" stroke-width="3"/><path d="M4 25L17 9l4 16z" fill="#c6fff7"/><path d="M17 9h30l-5 16H21z" fill="#5edfe8"/><path d="M47 9l13 16H42z" fill="#a0f4fc"/><path d="M21 25l11-16 10 16z" fill="#f3ffff"/><path d="M5 25h16l11 31z" fill="#56c4e3"/><path d="M21 25h21L32 56z" fill="#98f1ef"/><path d="M42 25h18L32 56z" fill="#2590b8"/><path d="M5 25h55" fill="none" stroke="#e0fffd" stroke-width="2"/>',
	'<path d="M14 30C14 0 50 0 50 30" fill="none" stroke="#603822" stroke-width="8"/><path d="M14 30C14 0 50 0 50 30" fill="none" stroke="#e2a563" stroke-width="5"/><path d="M5 20q16-2 23 14L49 23l10-6q0 17-28 25Q9 37 5 20" fill="#8ad17d" stroke="#325a3c" stroke-width="2"/><path d="M32 17C17 8 15 27 24 31l9 8 9-9c12-9 0-23-10-13" fill="#f48285" stroke="#6b402d" stroke-width="2"/><path d="M8 30h48l-4 23q-1 6-7 6H19q-6 0-7-6z" fill="#dc8b40" stroke="#563825" stroke-width="2.5"/><path d="M20 34l2 21M32 34v21M44 34l-2 21" stroke="#ffce72" stroke-width="5"/><path d="M13 46h38" stroke="#864922" stroke-width="2"/><rect x="4" y="26" width="56" height="10" rx="4" fill="#ffda91" stroke="#654120" stroke-width="2"/>'
]
static var icons:Array[Texture2D]=[]
static var panel:StyleBoxFlat

static func prepare()->void:
	if panel:return
	panel=StyleBoxFlat.new()
	panel.bg_color=Color("#164b42")
	panel.border_color=Color("#f3d996")
	panel.set_border_width_all(3)
	panel.set_corner_radius_all(32)
	panel.shadow_color=Color("#142d3040")
	panel.shadow_offset=Vector2(0,5)
	panel.shadow_size=5
	for data in ART:
		var picture:=Image.new()
		picture.load_svg_from_string('<svg width="64" height="64" viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg">'+data+'</svg>',2.)
		icons.append(ImageTexture.create_from_image(picture))

static func paint(hud,mid:float)->void:
	prepare()
	var origin:=Vector2(mid-330,32+float(hud.inset.y))
	hud.draw_style_box(panel,Rect2(origin,Vector2(660,81)))
	var gems:int=hud.market.campaign.profile.gems if hud.market else 0
	var cap:int=hud.market.game.player.CAPACITY if hud.market else 15
	var captions:=[hud.short_number(hud.balance),hud.short_number(gems),"%d / %d"%[hud.carried,cap]]
	var positions:=[0,224,426,660]
	var font:Font=ThemeDB.fallback_font
	for i in 3:
		var x:float=positions[i]
		var width:float=positions[i+1]-x
		var amount:String=captions[i]
		var points:=35
		var text_width:=font.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
		while text_width>width-85 and points>22:
			points-=1
			text_width=font.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
		var left:float=roundf(x+(width-60-text_width)*.5)
		var gold:bool=i==2 and hud.carried>=cap
		hud.draw_texture_rect(icons[i],Rect2(origin+Vector2(left,14),Vector2(52,52)),false)
		hud.draw_string(font,origin+Vector2(left+60,roundf(40+(font.get_ascent(points)-font.get_descent(points))*.5)),amount,HORIZONTAL_ALIGNMENT_LEFT,-1,points,Color("#ffcf61") if gold else Color("#fff9e2"))
		if i: hud.draw_line(origin+Vector2(x,21),origin+Vector2(x,60),Color("#c4edd137"),2.,true)
