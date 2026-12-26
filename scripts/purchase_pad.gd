extends Node3D
const Surface=preload("res://shaders/build_plot.gdshader")
signal paid(pad)
var code:String
var price:int
var remaining:int
var hold:=0.0
var pulse:=0.0
var wait_exit:=false
var caption:=Label3D.new()
var material:=ShaderMaterial.new()
var title:String
func setup(id:String,at:Vector3,label:String,cost:int) -> void:
	code=id
	position=at
	title=label
	price=cost
	remaining=cost
	material.shader=Surface
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2(1.43,1.04)
	var surface:=ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,mesh.get_mesh_arrays())
	surface.surface_set_material(0,material)
	var plane:=MeshInstance3D.new()
	plane.mesh=surface
	plane.position.y=.075
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)
	add_child(caption)
	caption.position.y=.33
	caption.pixel_size=.005
	caption.font_size=38
	caption.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	caption.modulate=Color("#fff6d2")
	caption.outline_size=9
	refresh()
func refresh() -> void: caption.text="%s\n%d ●"%[title,remaining]
func tick(dt:float,player,market) -> void:
	var offset:Vector3=player.position-position
	caption.visible=offset.length_squared()<16.0 or code.begins_with("open")
	if absf(offset.x)>.60 or absf(offset.z)>.40:
		hold=0
		pulse=0
		wait_exit=false
	elif not wait_exit and player.motion_input.length()<.10:
		hold=minf(.45,hold+dt)
		if hold>=.45 and market.money>0:
			pulse+=dt*100
			var payment:=mini(remaining,mini(market.money,int(pulse)))
			if payment>0:
				pulse-=payment
				remaining-=payment
				market.change_money(-payment)
				if remaining>0:refresh()
				if remaining==0:
					wait_exit=true
					paid.emit(self)
	else:
		hold=0
		pulse=0
	material.set_shader_parameter("hold",hold/.45)
