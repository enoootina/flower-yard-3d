extends "res://tests/context25.gd"

func overlays()->void:
	var v=g.signs25
	var cam:Camera3D=g.camera
	var guide=g.first17
	var hud=g.controls
	var samples:=0
	var placed:=0
	for size in [Vector2i(344,882),Vector2i(432,768),Vector2i(608,648),Vector2i(898,392)]:
		root.size=size
		await settle()
		hud.inset.y=52.
		ui.heading.offset_top=119.+hud.inset.y
		ui.heading.offset_bottom=177.+hud.inset.y
		ui.progress.offset_top=177.+hud.inset.y
		ui.progress.offset_bottom=187.+hud.inset.y
		g.estate.mini.arrange()
		g.book.arrange()
		await settle()
		for place in [m.DOCK,m.TREASURY,m.desk(0),m.MILL,m.KITCHEN,m.workshop_location("perfume"),m.loading_point()]:
			g.player.position=place
			m.refresh_status()
			guide.timer=0.
			guide.tick(0.)
			for k in 6:
				c.profile.labels=k%2==0
				g.book.orbit=k*PI/3.
				g.focus=place+Vector3.UP*.65
				cam.size=13.+3.*(k%3)
				g.position_camera()
				for pad in m.pads.values():
					if pad.visible:pad.tick(.001,g.player,m)
				m.fit_fixed_signs()
				m.truck_sign.visible=true
				m.truck_sign.get_meta("board").visible=true
				m.fit_manifest()
				v.display(g)
				var earlier:=[]
				for box in v.visible_boxes:
					check(v.usable.encloses(box),"Legible sign entirely on screen")
					for old in earlier:check(not box.intersects(old),"No sign overlap "+str(place))
					earlier.append(box)
					placed+=1
				for sign_view in [m.depot_plate,m.treasury.signboard]:
					check(sign_view.visible==sign_view.lettering.visible,"Badge and lettering never separate")
				check(m.truck_sign.visible==m.truck_sign.get_meta("board").visible,"Truck manifest visibility")
				if m.truck_sign.visible and g.truck.is_visible_in_tree() and c.region!=1:
					var body:=g.truck.get_child(0) as MeshInstance3D
					var hull:AABB=body.global_transform*body.get_aabb()
					var body_rect:=Rect2(cam.unproject_position(hull.position),Vector2.ZERO)
					for corner in 8:body_rect=body_rect.expand(cam.unproject_position(hull.get_endpoint(corner)))
					var ticket:Rect2=v.face(m.truck_sign.get_meta("board"))
					check(not ticket.intersects(body_rect),"Truck readable after turning the camera")
				if not c.profile.labels and place.distance_squared_to(m.loading_point())>24.:
					check(not m.truck_sign.visible,"Far truck does not cover the yard")
				samples+=1
		hud.update_insets()
	check(placed>20,"Legible labels remain on screen")
	print("Camera samples ",samples," placed ",placed)

func animation()->void:
	c.profile.calm=false
	ui.home()
	check(ui.modal.modulate.a<1.,"Window appears smoothly")
	await settle()
	var rect:Rect2=ui.modal.get_global_rect()
	await settle()
	await settle()
	check(ui.modal.modulate.a==1. and rect==ui.modal.get_global_rect(),"Animation preserves hit area")
	ui.close()
	c.profile.calm=true
	ui.home()
	check(ui.modal.modulate.a==1.,"Reduced motion is immediate")
	await tap(ui.find_button)
	check(ui.body.modulate.a==1.,"No motion on navigation")
	ui.close()

func run()->void:
	await spawn(true)
	g.set_process(false)
	await overlays()
	await animation()
	await cleanup()
	print("HUD and windows ",checks," checks, ",bad," failures")
	if bad==0:print("PASS: screen-space signs, compact interface and accessible transitions")
	quit(1 if bad else 0)
