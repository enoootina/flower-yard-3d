extends "res://tests/first17.gd"
# Isolated regional saves. Simulate stock and cash for each decision, then
# walk the final approach to the third stall using the actual guide button.

func purchase(g,id:String)->void:
	var m=g.market
	var pad=m.pads[id]
	m.money=pad.remaining
	g.player.position=pad.position
	pad.tick(3.,g.player,m)
	check(not m.pads.has(id),"Paid "+id)

func run()->void:
	root.size=Vector2i(390,850)
	for region in 3:
		var cfg:=ConfigFile.new()
		cfg.set_value("atlas","region",region)
		cfg.set_value("atlas","profile",{"unlocked":[true,true,true],"steps17":true})
		check(cfg.save(path)==OK,"Save fixture")
		var g=farm()
		var m=g.market
		var c=m.campaign
		var guide=g.first17
		var plan=guide.plan
		m.saving=false
		await settle(12)
		plan.update()
		check(plan.kind=="gather" and "Заказ" in plan.context and m.TYPES[0] in plan.context,"Regional order")
		m.shops[0].stock=2
		plan.update()
		check(plan.kind=="sell" and plan.here==m.desk(0),"Serve first order")
		c.retail(0,2)
		m.shops[0].stock=0
		m.treasury.set_amount(12)
		m.money=10
		plan.update()
		check(plan.kind=="cash" and ("22/"+str(m.pads.open1.remaining)) in plan.context,"First withdrawal")
		m.treasury.set_amount(0)
		purchase(g,"open1")
		purchase(g,"gate")
		plan.update()
		check(plan.kind=="gather" and "уровень" in plan.context and "12" in plan.heading,"Level harvest counts")
		c.record_collection(0,12)
		c.record_collection(1,8)
		m.earned=60
		m.treasury.set_amount(12)
		m.shops[0].stock=8
		m.shops[1].stock=8
		g.player.position=m.desk(1)
		plan.update()
		check(plan.kind=="sell" and plan.here==m.desk(1),"Finish current queue instead of withdrawing each sale")
		check("60/" in plan.context and str(c.challenge(c.GOALS[0])) in plan.context and plan.context.length()<=34,"Revenue goal by region")
		g.player.position=m.MILL
		g.expansion.nav.go(m.desk(0))
		plan.update()
		check(plan.here==m.desk(0),"Keep active sale route")
		g.expansion.nav.stop()
		m.shops[0].stock=0
		m.shops[1].stock=0
		plan.update()
		check(plan.kind=="gather","Small deposit can wait for the next order")
		m.treasury.set_amount(c.challenge(c.GOALS[0]))
		plan.update()
		check(plan.kind=="cash","Collect in batches between orders")
		m.earned=c.challenge(c.GOALS[0])
		plan.update()
		check(plan.kind=="victory","Revenue counts before withdrawal")
		c.advance()
		m.treasury.set_amount(m.hire_cost(0))
		m.money=0
		plan.update()
		check(plan.kind=="cash" and "сборщика" in plan.context,"Fund the next purchase first")
		m.money=m.treasury.amount
		m.treasury.set_amount(0)
		m.buy_staff(0)
		purchase(g,"mill")
		m.money=m.pads.open2.remaining
		g.player.position=m.MILL
		m.refresh_status()
		guide.timer=0.
		guide.tick(0.)
		check(guide.banner.visible and plan.pad=="open2","Show next action at the newly built table")
		if region==0:
			# The walkable mesh already excludes the future shop, even
			# before construction. The payment strip is inside this hole.
			g.player.position=m.stall(2)+Vector3(-.25,0,.94)
			await settle(12)
			await tap(guide.banner)
			for i in 420:
				await physics_frame
				if m.shops[2].open:break
			check(m.shops[2].open,"One tap must reach and pay the poppy pad")
			# One peony and fourteen poppies used to send the player back
			# to the peony stall forever instead of feeding the florist.
			g.player.collect(0,g.player.position)
			for i in 14:g.player.collect(2,g.player.position)
			plan.make_room()
			check(plan.here==m.desk(2),"Prefer the largest stack when clearing space")
			m.inputs=[1,2]
			plan.produce(3)
			check(plan.kind=="make" and plan.here==m.MILL,"Keep the final ingredient for a bouquet")
			g.player.position=m.MILL
			m.transfer()
			check(m.inputs==[2,2] and g.player.bundles.size()==14,"Use the peony at the table")
			g.player.collect(2,g.player.position)
			m.jam_input=2
			plan.produce(4)
			check(plan.kind=="make" and plan.here==m.KITCHEN,"A full basket can feed the jam cooker")
		g.free()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		await settle(3)
	print("Guide decisions ",checks," failures ",failures)
	if not failures:print("PASS: regional guidance, queued sales, batched cash, workshop and stall approach")
	quit(1 if failures else 0)
