extends Sprite3D
## Shared enamel sign face with camera-aligned lettering.
static var face:ImageTexture
var lettering:=Label3D.new()

func setup(parent:Node3D,at:Vector3,width:float,height:float,value:String,ink_size:float) -> void:
	if not face:
		var picture:=Image.new()
		picture.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="360" height="128"><rect x="4" y="6" width="352" height="118" rx="32" fill="#573e2c"/><rect x="4" y="2" width="352" height="116" rx="32" fill="#f3c878"/><rect x="9" y="7" width="342" height="106" rx="27" fill="#193e36"/></svg>')
		face=ImageTexture.create_from_image(picture)
	parent.add_child(self)
	texture=face
	position=at
	billboard=BaseMaterial3D.BILLBOARD_ENABLED
	pixel_size=.01
	scale=Vector3(width/3.6,height/1.28,1)
	render_priority=2
	no_depth_test=true
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(lettering)
	lettering.position=at
	lettering.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	lettering.render_priority=3
	lettering.no_depth_test=true
	lettering.font_size=64
	lettering.pixel_size=ink_size/64.
	lettering.outline_size=0
	lettering.modulate=Color("#fff5d5")
	lettering.text=value

# A fixed sign disappears as one piece before it can clip through a HUD edge.
func fit_in(camera:Camera3D,area:Rect2)->void:
	var size:=Vector2(3.6*scale.x,1.28*scale.y)*camera.get_viewport().get_visible_rect().size.y/camera.size
	var center:=camera.unproject_position(global_position)
	visible=area.encloses(Rect2(center-size*.5,size))
	lettering.visible=visible
