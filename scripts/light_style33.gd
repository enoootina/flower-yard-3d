extends RefCounted
## Only the world owns a light style. The costume studio and title keep
## their own lighting, and the farm clock continues to drive the weather.
const LABELS:=["Классика","Мягкий свет","Золотой сад"]

static func mode(profile:Dictionary)->int:
	var index=profile.get("light33")
	return index if index is int and index>=0 and index<LABELS.size() else 1

static func apply(climate)->void:
	var g=climate.g
	var index:=mode(climate.c.profile)
	var sun:DirectionalLight3D=g.sun
	var fill:DirectionalLight3D=g.fill
	var env:Environment=g.get_world_3d().environment
	# These properties otherwise persist when the user cycles back to Classic.
	sun.shadow_opacity=.78
	if env:
		env.glow_intensity=.48
		env.glow_hdr_threshold=.91
		env.adjustment_saturation=1.075
		env.adjustment_contrast=1.042
	var daylight:float=1.-climate.night
	var strength:=daylight*(.74 if climate.c.weather in ["Дождь","Снег"] else 1.)
	RenderingServer.global_shader_parameter_set("yard_style33",Vector2(strength if index>0 else 0.,strength if index==2 else 0.))
	if index==0:return
	# The two directional lights, fog and exposure have already been reset
	# from the actual weather this tick. No extra light or shadow pass.
	var amber:=index==2
	var hue:=Color("#ffcc8c") if amber else Color("#fffcf6")
	sun.light_color=sun.light_color.lerp(hue,(.54 if amber else .71)*strength)
	sun.light_energy*=1.-(.073 if amber else .128)*strength
	sun.shadow_opacity=lerpf(.78,.718 if amber else .654,strength)
	fill.light_energy+=(.094 if amber else .134)*strength
	fill.light_color=fill.light_color.lerp(Color("#abcaff") if amber else Color("#e7eeff"),.58*strength)
	if env:
		env.ambient_light_energy+=.038*strength
		env.ambient_light_color=env.ambient_light_color.lerp(Color("#adbdea") if amber else Color("#c2d7ee"),.29*strength)
		env.glow_intensity-=.245*strength
		env.glow_hdr_threshold+=.19*strength
		env.fog_density*=1.-.19*strength
		env.adjustment_saturation-=.044*strength
		env.adjustment_contrast+=.014*strength
