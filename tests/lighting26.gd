extends "res://tests/find24.gd"

func run()->void:
	await spawn(true)
	g.set_process(false)
	var weather=g.climate
	var lighting=weather.lighting26
	c.day=65.
	c.weather="Ясно"
	c.profile.detail=2
	c.profile.battery=false
	g.focus=m.DOCK
	weather.light()
	var day_angle:Vector3=g.sun.rotation_degrees
	# Exercise the world detail tick between light updates, as in live play.
	for mode in [false,true]:
		c.profile.dusk26=mode
		var anchor:=Vector3.ZERO
		for t in [10.,66.,124.,185.,227.]:
			c.day=t
			weather.light()
			var expected:Vector3=g.sun.rotation_degrees
			if t==10.:anchor=expected
			g.living15.tick(.26)
			check(g.sun.rotation_degrees.is_equal_approx(expected),"Detail tick must not overwrite lighting at "+str(t))
			if mode:check(expected.is_equal_approx(anchor),"Locked dusk at "+str(t))
			check(c.day==t and c.evening()==(t>=150.),"Sun override must not change the market clock")
	c.profile.dusk26=false
	c.day=65.
	weather.light()
	for size in [8.,18.,30.,72.,110.]:
		g.camera.size=size
		g.overview=size>30.
		g.position_camera()
		var distance:float=g.camera.position.distance_to(g.focus)
		check(g.camera.far>=distance+size*.5+4.,"Ground inside orthographic range at "+str(size))
	g.overview=false
	g.camera.size=18.
	g.position_camera()
	check(g.camera.far<=96.,"Close view has a bounded shadow volume")
	var old_atlas:ImageTexture=lighting.atlas
	var bakes:int=lighting.bake_count
	check(old_atlas and old_atlas.get_size()==Vector2(256,192),"Footprint texture")
	check(lighting.lamps.size()==2,"Two real facade lights")
	check(lighting.light_spots.size()==6,"Six street lanterns")
	check(g.land.step_mat.get_shader_parameter("yard_atlas")==old_atlas and g.paving.material_override.get_shader_parameter("yard_atlas")==old_atlas,"Compact atlas shared by both stone surfaces")
	for light in lighting.lamps:check(not light.visible and not light.shadow_enabled,"No daylight overdraw")
	for k in range(0,240,2):
		c.day=float(k)
		weather.light()
		check(g.sun.global_transform.is_finite() and g.fill.global_transform.is_finite(),"Cycle lighting is finite")
		check(g.sun.light_energy>=.20 and g.sun.light_energy<1.10,"Key power bounded")
		check(weather.daylight>=0. and weather.daylight<=1.,"Window power bounded")
	check(lighting.bake_count==bakes and lighting.atlas==old_atlas,"No rebake across day, sunset and night")
	c.day=191.
	c.weather="Дождь"
	m.daylife.dampness=.91
	weather.light()
	check(day_angle.distance_to(g.sun.rotation_degrees)>11.,"Moving sun")
	for light in lighting.lamps:check(light.visible and light.light_energy>.9,"Illuminated doorway")
	g.living15.quality=0
	g.living15.reduction=2
	weather.light()
	for light in lighting.lamps:check(not light.visible,"Adaptive quality disables local lights")
	g.living15.reduction=0
	g.living15.quality=2
	weather.light()
	for light in lighting.lamps:check(light.visible,"Local lights recover with quality")
	c.profile.battery=true
	weather.light()
	for light in lighting.lamps:check(not light.visible,"Battery mode")
	c.profile.battery=false
	g.focus=Vector3(14,0,9)
	weather.light()
	for light in lighting.lamps:check(not light.visible,"Distant workshop")
	var mesh:=preload("res://scripts/joinery26.gd").chest() as ArrayMesh
	check(mesh.get_surface_count()==1 and mesh.get_aabb().end.y>1.,"Treasury cast in one batch")
	await cleanup()
	print("Lighting26 ",checks," checks, ",bad," failures")
	if bad==0:print("PASS: lighting, day cycle, shared ground shading, detail levels and lamp distance")
	quit(1 if bad else 0)
