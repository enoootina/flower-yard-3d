extends "res://tests/context25.gd"
## Capture real controls after animation, without adding UI or changing the artwork.
func shot(id:String)->void:
	await settle()
	await settle()
	if DisplayServer.get_name()=="headless":return
	m.fit_fixed_signs()
	g.signs25.display(g)
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	check(pic and pic.save_png("res://build/menu25-"+id+".png")==OK,id)

func prepare_one(late:bool)->void:
	await spawn(late)
	g.set_process(false)
	nav=g.expansion.nav
	ctx=nav.context
	ui.refresh()
	g.first17.timer=0.
	g.first17.tick(0.)
	m.refresh_status()

func run()->void:
	DirAccess.make_dir_recursive_absolute("res://build")
	await prepare_one(false)
	g.focus=g.player.position+Vector3(0,.65,.85)
	g.position_camera()
	g.first17.tick(0.)
	m.fit_fixed_signs()
	g.signs25.display(g)
	await shot("first")
	await inspect(m.stall(0)+Vector3.UP,"shop",0)
	await shot("peonies")
	var b=g.bushes.filter(func(it):return it.visible and it.kind==0)[0]
	await inspect(b.position+Vector3.UP*.43,"bush",b)
	await shot("plant")
	await cleanup()
	await prepare_one(true)
	await inspect(m.stall(0)+Vector3.UP,"shop",0)
	await shot("shop")
	await inspect(m.DOCK+Vector3(0,1.18,-1.3),"warehouse")
	await shot("store")
	ui.close()
	g.player.position=m.DOCK
	m.goods=[7,4,9,1,1,1,1,2]
	m.room_art.inspect_stock(m.goods,m.LIMIT[m.storage_tier])
	m.stock25.sync(m.goods,m.LIMIT[m.storage_tier])
	m.refresh_status()
	g.camera.size=10.4
	g.focus=m.DOCK+Vector3(0,1.2,-1.)
	g.position_camera()
	m.fit_fixed_signs()
	g.signs25.display(g)
	await shot("barn")
	m.goods.fill(0)
	g.camera.size=15.4
	await inspect(m.workshop_location("perfume")+Vector3(0,1.,-.53),"production","perfume")
	await shot("factory")
	m.goods[1]=2
	ui.FarmPages.open_recipe(ui,"perfume")
	await shot("recipe")
	ui.FarmPages.open_recipe(ui,"mill")
	await shot("ingredients")
	ui.FarmPages.open_recipe(ui,"kettle")
	await shot("honey")
	await cleanup()
	if bad==0:print("PASS: first steps and context views")
	quit(1 if bad else 0)
