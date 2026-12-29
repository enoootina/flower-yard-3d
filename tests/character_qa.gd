extends SceneTree
var errors:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	if not ok:
		errors+=1
		push_error(what)
func run()->void:
	root.size=Vector2i(540,960)
	for width in [1,2,3]:
		seed(34567)
		var g=load("res://scenes/garden.tscn").instantiate()
		g.persist_trade=false
		root.add_child(g)
		g.set_physics_process(false)
		g.set_process(false)
		g.player.set_physics_process(false)
		var m=g.market
		m.campaign.sector=4
		m.campaign.level=6
		m.shops[0].width=width
		m.mark_queue(0)
		m.spawn_clock=1000.
		for _frame in 4:await physics_frame
		for i in width*6:check(m.client_spawn(true),"Client could not join")
		for c in m.visitors:
			c.vip=true
			c.patience=22.
			c.order=3
		var b=m.visitors[0]
		b.skin.regular_uniform(false)
		m.visitors[1].skin.regular_uniform(true)
		for j in 3:
			m.routes.index_actors(m.workers,m.visitors)
			m.clients(.05)
		for lane in width:
			for i in 6:
				var p=m.shops[0].lanes[lane][i]
				for n in range(maxi(0,lane-1),lane+1):
					for j in range(maxi(0,i-1),mini(i+2,6)):
						var q=m.shops[0].lanes[n][j]
						if p!=q:check(p.outfit!=q.outfit,"Diagonal twinning")
		for zoom in [12.8,18.,24.]:
			g.camera.size=zoom
			var rects:Array[Rect2]=[]
			check(b.patience_arc and b.patience_arc.visible and b.patience_arc.mesh!=null,"Missing countdown ring")
			for c in m.visitors:
				check(c.bubble.visible,"Customer at slot missing a card")
				var size:Vector2=c.bubble.mesh.size*root.get_visible_rect().size.y/zoom
				var rect:=Rect2(g.camera.unproject_position(c.bubble.global_position)-size*.5,size)
				for other in rects:check(not rect.intersects(other),"Cards overlap by "+str(rect.intersection(other)))
				rects.append(rect)
		g.player.position=m.desk(0)
		m.shops[0].stock=3*width
		m.update_stock(0)
		for j in 9:m.clients(.05)
		await create_timer(1.05).timeout
		for lane in width:
			var owner=m.shops[0].lanes[lane][0]
			check(owner.purchased and owner.received==3,"Missing paid units")
			check(owner.parcel.get_child_count()==4,"Wrapper + three actual items")
			check(owner.parcel.get_parent()==owner.skin.shopping_hand,"Detached parcel")
			check(owner.skin.has_package and owner.skin.mood=="joy","Reaction on handover")
		var rows=m.guest_snapshot()
		m.restore_guests(rows)
		for i in rows.size():
			var c=m.visitors[rows.size()+i]
			check(c.outfit==rows[i].outfit,"Outfit lost")
			if i==0:check(c.skin.regular=="cook" and c.skin.cap.visible and c.skin.cap.get_parent().bone_name=="head","Missing chef cap")
			if i==1:check(c.skin.regular=="post","Missing postal bag")
			if c.purchased:check(c.received==3,"Missing pieces after load")
		print("lanes=",width," active cards=",width*6," customers paid=",width," units delivered=",width*3)
		g.free()
		for _frame in 3:await physics_frame
	print("FAILED" if errors else "PASS: card spacing, neighbour selection, transfer, outfit and amount restored")
	quit(1 if errors else 0)
