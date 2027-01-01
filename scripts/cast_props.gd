extends RefCounted
const Finish=preload("res://scripts/cast_finish.gd")
## Portrait accessories. Slot order follows folio sheets 3 and 4 (not save
## indices). A one-handed object has its grip at the origin. Two-handed
## objects pivot between the palms; all dimensions are in world units.
const Flora=preload("res://scripts/flora26.gd")
const Peonies=preload("res://scripts/basket_peonies.gd")
const IVORY:=Color("#fff0cf")
const CREAM:=Color("#fff9e7")
const METAL:=Color("#e9b051")
const LIGHT:=Color("#ffe3a2")
const WOOD:=Color("#ac5f31")
const OAK:=Color("#874323")
const HIDE:=Color("#663426")
const ROSE:=Color("#f45e84")
const RUBY:=Color("#c22e4b")
const LEAF:=Color("#60903d")
const NAVY:=Color("#183143")
const LABELS:=["FieldBasket","CutFlowers","CoinPurse","ValleyMap","FloristBouquet","Preserves","Honeycomb","Perfume","MarketTote","Letter","Court","LayerCake","Violets","Parasol","Herbarium","Daisies","Produce","Catch","Helmet","Cane","Shears"]
static var cache:={}

class Workshop:
	extends "res://scripts/procedural_meshes.gd"
	var weave_segments:=96

	func sweep(first:int,b:Basis,p:=Vector3.ZERO)->void:
		var normal:=b.inverse().transposed()
		for i in range(first,verts.size()):
			verts[i]=p+b*verts[i]
			normals[i]=(normal*normals[i]).normalized()

	func vertex(p:Vector3,n:Vector3,c:Color)->void:
		verts.append(p)
		normals.append(n.normalized())
		colors.append(c)

	func bridge(first:int,n:int)->void:
		for i in n:
			var a:=first+i
			var b:=first+(i+1)%n
			indices.append_array(PackedInt32Array([a,b,a+n,b,b+n,a+n]))

	# Turn a sequence of (height, half width, half depth) sections.
	# A lower exponent gives flat faces with smoothly rolled corners.
	func turn(p:Vector3,rows:Array,c:Color,n:=24,square:=1.)->void:
		for j in rows.size():
			var prev=rows[maxi(0,j-1)]
			var next=rows[mini(rows.size()-1,j+1)]
			var dy:float=next[0]-prev[0]
			for i in n:
				var u:=i*TAU/n
				var x:=cos(u)
				var z:=sin(u)
				if absf(x)<.00001:x=0.
				if absf(z)<.00001:z=0.
				var a:=signf(x)*pow(absf(x),square)
				var b:=signf(z)*pow(absf(z),square)
				var nx:=signf(x)*pow(absf(x),2.-square)
				var nz:=signf(z)*pow(absf(z),2.-square)
				var slope:float=a*nx*(next[1]-prev[1])+b*nz*(next[2]-prev[2])
				var dir:=Vector3(nx*dy,-slope,nz*dy)
				if dir.length_squared()<.0000000001:dir=Vector3(x,0,z)
				var tint:Color=rows[j][3] if rows[j].size()>3 else c
				vertex(p+Vector3(a*rows[j][1],rows[j][0],b*rows[j][2]),dir,tint)
			if j:bridge(verts.size()-2*n,n)

	func padded(p:Vector3,size:Vector3,c:Color,bevel:=.009,power:=.23)->void:
		var h:=size.y*.5
		var x:=size.x*.5
		var z:=size.z*.5
		var r:=minf(bevel,minf(h,minf(x,z))*.75)
		turn(p,[[-h,.0001,.0001],[-h,x-r,z-r,c.darkened(.2)],[-h+r,x,z], [h-r,x,z],[h,x-r,z-r,c.lightened(.14)],[h,.0001,.0001]],c,16,power)

	func line(a:Vector3,b:Vector3,d:float,c:Color)->void:
		var v:=b-a
		shape("stalk",(a+b)*.5,Vector3(d,v.length(),d),c,Quaternion(Vector3.UP,v.normalized()).get_euler())

	func bead(p:Vector3,d:float,c:Color)->void:
		shape("petal",p,Vector3.ONE*d,c)

	func ball(p:Vector3,size:Vector3,c:Color,tilt:=.0)->void:
		shape("round",p,size,c,Vector3(0,0,tilt))

	func cord(path:Array,r:float,c:Color,axis:=Vector3.BACK,sides:=7,closed:=false)->void:
		for j in path.size():
			var a:Vector3=path[(j-1+path.size())%path.size()] if closed or j>0 else path[j]
			var b:Vector3=path[(j+1)%path.size()] if closed or j+1<path.size() else path[j]
			var tangent:=(b-a).normalized()
			var x:Vector3=axis.slide(tangent).normalized()
			if x.length_squared()<.5:x=Vector3.UP.slide(tangent).normalized()
			var z:=x.cross(tangent)
			for i in sides:
				var t:=TAU*i/sides
				var normal:=x*cos(t)+z*sin(t)
				vertex(path[j]+normal*r,normal,c.darkened(.15*maxf(0.,-normal.y)))
			if j:bridge(verts.size()-sides*2,sides)
		if closed:
			var start:=verts.size()-sides*path.size()
			for i in sides:
				var a:=start+i
				var b:=start+(i+1)%sides
				var delta:=sides*(path.size()-1)
				indices.append_array(PackedInt32Array([a+delta,b+delta,a,b+delta,b,a]))

	func rim(p:Vector3,w:float,d:float,r:float,c:Color,front:=false,n:=24)->void:
		var path:=[]
		for i in n:
			var angle:=TAU*i/n
			path.append(p+Vector3.RIGHT*w*cos(angle)+(Vector3.UP if front else Vector3.BACK)*d*sin(angle))
		cord(path,r,c,Vector3.BACK if front else Vector3.UP,6,true)

	func daisy(p:Vector3,r:float,c:Color,petals:=9,angle:=0.)->void:
		for i in petals:
			var t:=i*TAU/petals+angle
			var d:=Vector3(sin(t),cos(t),.1)
			shape("petal",p+d*r*.56,Vector3(4.35/petals,1.,.34)*r,c,Vector3(.0,.0,-t))
		ball(p+Vector3.BACK*.18*r,Vector3(.68,.66,.42)*r,Color("#eda42a"))

	# Petals grow from the calyx, broaden and then curl toward the light.
	# Each ring has a lighter lip and a darker vein at the base.
	func blossom(r:float,c:Color,count:int,angle:float)->void:
		for i in count:
			var t:=TAU*i/count+angle
			var start:=verts.size()
			var w:=2.46/count
			var vein:=c.lerp(Color("#dd4969" if count==5 else "#e2b675"),.66)
			var lip:=c.lerp(Color("#fff6e9"),.43)
			turn(Vector3.ZERO,[[.045,.055,.05,vein],[.27,w*.58,.114,vein.lerp(c,.47)],
				[.56,w*.92,.137,c],[.77,w*.95,.119,c.lerp(lip,.58)],[.957,w*.61,.091,lip],[1.028,.036,.027,lip]],c,8)
			var curl:=.199+.07*cos(3.*t+.9)
			for k in range(start,verts.size()):
				var v:=verts[k]
				verts[k].z+=curl*v.y*v.y+.38*v.x*v.x
				normals[k].y-=normals[k].z*curl*2.*v.y
				normals[k].x-=normals[k].z*.76*v.x
			sweep(start,Basis(Vector3.BACK,-t).scaled(Vector3.ONE*r))
		ball(Vector3.BACK*.151*r,Vector3(.58,.58,.41)*r,Color("#e59128"))
		for i in 6:
			var t:=TAU*i/6+angle
			bead(Vector3(.173*cos(t),.173*sin(t),.308)*r,.143*r,Color("#ffdd6d"))

	func bow(p:Vector3,c:Color,size:float)->void:
		var start:=verts.size()
		for s in [-1,1]:
			# Curve each loop as a tapered folded ribbon, then cut
			# a notch in its hanging end. The reverse side stays shaded.
			for j in 16:
				var t:=TAU*j/15.
				var span:=.47-.47*cos(t)
				var at:=Vector3(s*(.012+.075*span),.038*span,.021*sin(t)+.003)
				var half_width:=.012+.022*span
				for k in 8:
					var v:=TAU*k/8.
					var rise:=cos(v)
					var tangent:=Vector3(s*.0352*sin(t),.01786*sin(t),.021*cos(t)).normalized()
					var across:=Vector3(-s*.476,.934,.0).slide(tangent).normalized()
					var up:=across.cross(tangent)
					var knot:Vector3=at+across*rise*half_width+up*(.004*sin(v)-.004*rise*rise*s)
					var normal:Vector3=up*sin(v)+across*rise*.45
					vertex(knot,normal,c.darkened(.045+.181*(1.-maxf(.0,sin(t)))+.125*absf(rise)-.103*span))
				if j:bridge(verts.size()-16,8)
			for j in 10:
				var f:=j/9.
				var at:=Vector3(s*(.003+.059*f+.006*sin(TAU*f)),-.131*f,.003+.018*f+.008*sin(TAU*f))
				for k in 8:
					var v:=TAU*k/8.
					var rise:=cos(v)
					var across:=Vector3(.88,.431*s,.0)
					var tail:=at+across*rise*(.013+.011*f)+Vector3.FORWARD*(.003*sin(v)+.005*rise*rise)
					if j==9:tail.y+=.014*(1.-absf(rise))
					var normal:=Vector3.FORWARD*sin(v)+across*rise*.31
					vertex(tail,normal,c.darkened(.025+.087*f+.16*absf(rise)-.073*sin(TAU*f)))
				if j:bridge(verts.size()-16,8)
		ball(Vector3(.0,.0,-.013),Vector3(.048,.038,.049),c.darkened(.18))
		ball(Vector3(0,.0,.009),Vector3(.043,.047,.045),c.lightened(.1))
		sweep(start,Basis.from_scale(Vector3.ONE*size),p)

static func make(slot:int)->Node3D:
	var root:=Node3D.new()
	root.name=LABELS[slot]
	if slot==10:return root
	if not cache.has(slot):
		var a:=Workshop.new()
		match slot:
			0,8,16:basket(a,slot)
			1:crate(a)
			2:purse(a)
			3:map_leaf(a)
			4:bouquet(a)
			5:preserves(a)
			6:comb(a)
			7:perfume(a)
			9:letter(a)
			11:cake(a)
			12:violets(a)
			13:umbrella(a)
			14:book(a)
			15:daisies(a)
			17:case_model(a)
			18:helmet(a)
			19:cane(a)
			20:shears(a)
		Finish.finish(a,slot,Finish.PROP)
		var surface:=a.finish()
		if slot in [2,5,6,7,17,18,19,20]:
			var finish:=surface.surface_get_material(0).duplicate() as StandardMaterial3D
			finish.roughness=.29 if slot in [5,7] else .55
			finish.metallic_specular=.46 if slot in [5,7] else .37
			if slot in [5,7]:
				finish.rim_enabled=true
				finish.rim=.21
				finish.rim_tint=.35
			surface.surface_set_material(0,finish)
		cache[slot]=surface
	var piece:=MeshInstance3D.new()
	piece.mesh=cache[slot]
	root.add_child(piece)
	if slot==13:
		var cover:=MeshInstance3D.new()
		cover.mesh=cache["canopy"]
		root.add_child(cover)
	return root

static func extra(slot:int)->Node3D:
	return make(20) if slot==0 else Node3D.new()

# Cut flowers use the same rolled petals as the travelling peonies. Stems,
# the underside of each leaf and centres remain visible in profile.
static func peony(a:Workshop,p:Vector3,r:float,aim:Vector3,phase:float)->void:
	var v:=aim.normalized()
	a.ball(p-v*r*.134,Vector3(1.12,.62,.96)*r,Color("#456224"))
	Peonies.leaves(a,p-v*r*.25,phase,r)
	var first:=a.verts.size()
	Peonies.flower(a,p,aim,r,phase,true)
	for i in range(first,a.verts.size()):
		# The outward curl catches the light, the petal base stays carmine.
		var c:Color=a.colors[i]
		var rise:float=(a.verts[i]-p).dot(v)/r
		var edge:=smoothstep(.21,.96,rise)
		a.colors[i]=Color(c.r*.91,c.g*.91,c.b*1.018).darkened(.23*(1.-edge))

static func sprig(a:Workshop,p:Vector3,aim:Vector3,r:float,count:int)->void:
	var v:=aim.normalized()
	var base:=p-v*r*1.93
	var first:=a.colors.size()
	a.line(base,p,.008,LEAF)
	for i in count:
		var t:=TAU*i/count
		var d:=Vector3(cos(t),.4+.16*cos(t*4.),sin(t))
		var pivot:=p+d*r*.61
		var stem:=base.lerp(pivot,.61)
		a.line(base,stem,.005,LEAF)
		a.line(stem,pivot,.004,LEAF)
		var rot:=Basis(Quaternion(Vector3.UP,(v+d*.9).normalized()))
		Flora.blossom(a,1,pivot,r*1.52,rot,.16+.11*sin(t*3.),true)
	Flora.blossom(a,1,p+.66*r*v,1.8*r,Basis(Quaternion(Vector3.UP,v)),.18,true)
	# Violet shadows at the junctions keep the florets distinct in the sun.
	for i in range(first,a.colors.size()):
		var c:Color=a.colors[i]
		if c.b>c.r and c.b>c.g:
			var exposure:=smoothstep(-.4,.74,(a.verts[i]-p).dot(v)/r)
			a.colors[i]=Color(c.r*.91,c.g*.91,c.b).darkened(.29-.16*exposure)

static func lavender(a:Workshop,p:Vector3,r:float,seed:float)->void:
	var start:=a.verts.size()
	a.line(Vector3.ZERO,Vector3.UP*.163,.005,LEAF)
	for i in 12:
		var t:=i*2.39
		var v:=Vector3(.013*cos(t),.056+i*.01,.013*sin(t))
		var bud:=Color("#573b81").lerp(Color("#c09ed8"),.045*i)
		a.shape("petal",v,Vector3(.021-i*.0005,.037-i*.001,.023),bud,Vector3(.54*sin(t),0,-.52*cos(t)))
	a.sweep(start,Basis(Vector3.BACK,seed).scaled(Vector3.ONE*r),p)

# Traversing a ring follows both over/under directions of the cane.
# A low relief running across the rows catches the three-quarter key light.
static func rattan(a:Workshop,slot:int,size:Vector3,bottom:float)->void:
	var n:=a.weave_segments
	var square:=.59 if slot==8 else 1.
	var wood:=Color("#76452a") if slot==0 else Color("#996c3c")
	var straw:=Color("#c7955e") if slot==0 else Color("#deb782")
	var w:=size.x*.5
	var d:=size.z*.5
	var h:=size.y
	var flare:=.11 if slot==8 else .25
	# Recess the liner inside the woven rim. A flat cap cut through the
	# stems when the camera looked into the bag over the wrist.
	var inner:=wood.darkened(.43)
	a.turn(Vector3.UP*bottom,[[.0,.0001,.0001],[.0,w*(.945-flare),d*(.945-flare)],
		[.016,w*(1.-flare),d*(1.-flare)],[h,w,d],[h+.004,w-.008,d-.008,wood],
		[h-.023,w-.016,d-.013,inner],[h-.058,w-.027,d-.026,inner.darkened(.28)],
		[h-.073,.0001,.0001,inner.darkened(.53)]],inner,40,square)
	var edge:=[]
	for row in 9:
		for j in 4:
			var t:float=(row+[.014,.204,.796,.986][j])/9.
			var u:=1.-flare*(1.-t)+.018*sin(t*PI)
			for k in n:
				var angle:=TAU*k/n
				var x:=cos(angle)
				var z:=sin(angle)
				if absf(x)<.00001:x=.0
				if absf(z)<.00001:z=.0
				var flip:=1. if row%2 else -1.
				var wave:=cos(16.*angle)*flip
				var out:=Vector3(signf(x)*pow(absf(x),2.-square),-.13,signf(z)*pow(absf(z),2.-square)).normalized()
				var p:=Vector3(signf(x)*pow(absf(x),square)*w*u,bottom+t*h,signf(z)*pow(absf(z),square)*d*u)
				var mid:=j in [1,2]
				var sheen:=.071+.132*wave+.077*sin(angle*8.+3.*row)+.128*t
				var col:=wood.lerp(straw,sheen).darkened(.14*pow(2.*t-1.,4.))
				var offset:float=(.005 if mid else .001)+wave*.002
				var normal:=out+Vector3.UP*(.284 if j>=2 else -.43)+Vector3(-z,0,x)*sin(16.*angle)*flip*.24
				a.vertex(p+out*offset,normal,col if mid else col.darkened(.187))
				if row==8 and j==3:edge.append(p)
			if j:a.bridge(a.verts.size()-2*n,n)
	# Tilt a thin upright strip over every other course. Edge shadows
	# on the crossings distinguish cane from a stack of clay rings.
	for k in 32:
		for j in 10:
			var t:=.049+j*.103
			var u:=1.-flare*(1.-t)+.018*sin(t*PI)
			for ix in 3:
				var angle:=TAU*k/32.+(ix-1)*.067
				var x:=cos(angle)
				var z:=sin(angle)
				if absf(x)<.00001:x=.0
				if absf(z)<.00001:z=.0
				var out:=Vector3(signf(x)*pow(absf(x),2.-square),-.13,signf(z)*pow(absf(z),2.-square)).normalized()
				var p:=Vector3(signf(x)*pow(absf(x),square)*w*u,bottom+t*h,signf(z)*pow(absf(z),square)*d*u)
				var pattern:=1. if (k+j)%2==0 else -.42
				var offset:=.003+.004*pattern
				var color:=wood.lerp(straw,.157+.083*pattern) if ix==1 else wood.darkened(.19)
				a.vertex(p+out*offset,out+Vector3.UP*(.33*pattern),color)
				if j and ix:
					var v:=a.verts.size()-1
					a.indices.append_array(PackedInt32Array([v-4,v-3,v-1,v-3,v,v-1]))
	# Roll the edge into a thick double braid and round the corners.
	a.cord(edge,.014,wood.lerp(straw,.42),Vector3.UP,7,true)
	var cord:=[]
	for i in n:
		var angle:=TAU*i/n
		var offset:=Vector3(cos(angle),0,sin(angle))*.012
		cord.append(edge[i]+offset+Vector3.UP*(.009*sin(18.*angle)))
	a.cord(cord,.004,wood,Vector3.UP,5,true)
	# Offset a matching pair of handles on the low market bag.
	for side in ([-1,1] if slot==8 else [0]):
		var handle:=[]
		for j in 31:
			var theta:=PI*j/30.
			var x:=cos(theta)
			var radius:=w*(.59 if slot==8 else .92)
			handle.append(Vector3(x*radius,lerpf(bottom+h-.036,-.006,pow(sin(theta),.87)),side*d*(1.-.86*sin(theta))))
		a.cord(handle,.014 if slot==8 else .021,wood.lerp(straw,.48))
		for s in [-1,1]:
			var q:Vector3=handle[0 if s==1 else 30]
			a.ball(q,Vector3(.059,.072,.036),wood.darkened(.12))
		for j in 7:
			var angle:=PI*.5+(j-3)*.06
			var x:=cos(angle)
			if side==0:
				a.ball(Vector3(x*w*.92,lerpf(bottom+h-.036,-.006,pow(sin(angle),.87)),0),Vector3(.018,.048,.048),wood)

static func basket(a:Workshop,slot:int)->void:
	if slot==0:
		rattan(a,slot,Vector3(.386,.226,.293),-.495)
		for i in 9:
			var u:=TAU*i/9.
			Flora.garden_leaf(a,Vector3(.121*cos(u),-.272,.096*sin(u)),u,.119,.046,.071+.026*sin(3.*u),LEAF)
		for i in 6:
			var u:=TAU*i/6.
			var d:=Vector3(cos(u),0,sin(u))
			var p:=Vector3(.12*d.x,-.261+.018*cos(2.75*u),.084*d.z)
			peony(a,p,.09+.013*sin(2.45*u),Vector3.UP+d*.95,u)
		peony(a,Vector3(-.048,-.208,-.021),.112,Vector3(-.13,1.,.51),.21)
		peony(a,Vector3(.08,-.198,.006),.099,Vector3(.4,1.,.62),2.82)
		# The carrier grips just off centre. Widen the outer half of the
		# willow bowl while keeping the handle closed around the hand.
		for i in a.verts.size():
			var p:=a.verts[i]
			var flare:=1.+.223*smoothstep(.04,.18,-p.y)
			if p.x<0.:
				p.x*=flare
				a.verts[i]=p
				a.normals[i]=(a.normals[i]/Vector3(flare,1.,1.)).normalized()
	elif slot==8:
		rattan(a,slot,Vector3(.388,.241,.205),-.476)
		# Bed of cut foliage behind the low row of daisies. Sink the
		# stalks and both peonies below the upper braid on each side.
		for i in 7:
			var root:=Vector3(-.129+.039*i,-.253,-.02)
			a.line(root-Vector3.UP*.052,root,.006,LEAF)
			for side in [-1,1]:
				var foot:=root+Vector3(.0,-.021,.025*side)
				Flora.garden_leaf(a,foot,side*(1.71+.75*sin(2.07*i)),.079,.034,.057+.024*sin(i*2.18),LEAF.darkened(.174))
				a.ball(foot,Vector3(.078,.08,.063),LEAF.darkened(.43))
			lavender(a,root,.88+.23*sin(i*2.31),.48-.171*i)
		peony(a,Vector3(.101,-.207,.034),.072,Vector3(.43,1.,.51),1.3)
		peony(a,Vector3(.036,-.233,.055),.047,Vector3(-.49,.62,1.),.43)
		# Embroider a single rose on the woven front. The raised petals,
		# stems and leaves all follow the taper of the bag.
		var embroidery:=a.verts.size()
		var flower:=Vector3(-.035,-.388,.0)
		var thread:=Color("#567535")
		for s in [-1,1]:
			var anchor:=flower+Vector3(.067*s,.041,.002)
			a.cord([flower,anchor,anchor+Vector3(s*.024,.037,0)],.005,thread)
			a.ball(anchor,Vector3(.043,.112,.017),thread,-s*.828)
			a.ball(anchor+Vector3(.032*s,-.029,.001),Vector3(.082,.035,.018),thread.lightened(.09),s*.13)
			a.ball(anchor+Vector3(-.036*s,.032,.001),Vector3(.033,.072,.016),thread.lightened(.2),s*.133)
			for k in 6:
				var ang:float=TAU*k/6.+.21*s
				var offset:=Vector3(sin(ang),cos(ang),.0)
				var petal:Vector3=flower+offset*(.024+.013*s)+Vector3.BACK*(.015-.005*s)
				a.ball(petal,Vector3(.049,.059,.026)*(.89+s*.16),Color("#d7556e").lightened(.089*s+.065*sin(ang)),-ang)
		a.ball(flower+Vector3.BACK*.034,Vector3(.04,.04,.019),Color("#a72f48"))
		a.bead(flower+Vector3.BACK*.044,.021,Color("#efae5c"))
		for i in range(embroidery,a.verts.size()):
			var p:=a.verts[i]
			var taper:=clampf((p.y+.476)/.241,.0,1.)
			var depth:=.1025*(.89+.11*taper+.018*sin(PI*taper))
			p.z+=depth*pow(1.-pow(minf(.978,absf(p.x)/.185),3.389),.295)+.006
			a.verts[i]=p
		for i in 3:
			var p:=Vector3(-.044+.043*i,-.168+.026*sin(2.4*i),.064)
			a.line(p,Vector3(p.x,-.245,.04),.004,thread)
			a.daisy(p,.036-.002*i,Color("#d1c5b7"),8,.33*i)
		a.bow(Vector3(.121,-.226,.112),Color("#d44e67"),.836)
	else:
		rattan(a,slot,Vector3(.351,.215,.242),-.398)
		a.ball(Vector3(0,-.217,0),Vector3(.30,.105,.19),LEAF.darkened(.39))
		for i in 6:
			var u:=TAU*i/6.
			var p:=Vector3(.093*cos(u),-.173,.073*sin(u))
			a.ball(p,Vector3(.108,.113,.108),Color("#e99540") if i%2 else Color("#cb3232"))
			a.line(p+Vector3.UP*.042,p+Vector3(.013,.081,0),.007,OAK)
			Flora.garden_leaf(a,p+Vector3.UP*.06,u,.086,.029,.026,LEAF)
		# The tall cut stems fan above the fruit, leaving the centre
		# of the handle clear for the shopper's fingers.
		for i in 6:
			var foot:=Vector3(.069+.008*i,-.173+.005*cos(i),.027*sin(i*2.39))
			var lean:=-.017-.091*i
			var height:=1.63+.166*sin(i*1.72)-i*.041
			lavender(a,foot,height,lean)
			Flora.garden_leaf(a,foot,.48+i*.81,.095,.023,.12,LEAF)
		for j in 3:
			var stem:=Vector3(.115+.029*j,.057+.024*sin(j*2.2),-.031)
			a.line(Vector3(.083,-.18,.01),stem,.0045,LEAF)
			a.daisy(stem,.019,CREAM,7,j*.4)

static func crate(a:Workshop)->void:
	a.padded(Vector3(.0,-.012,.0),Vector3(.571,.217,.28),Color("#2b1d16"))
	for side in [-1,1]:
		for i in 3:
			var y:float=-.091+.091*i
			# Walnut slats, darker where the foliage overhangs the upper one.
			var c:Color=[Color("#684130"),Color("#794b32"),Color("#603c29")][i]
			a.padded(Vector3(.0,y,.151*side),Vector3(.602,.079,.031),c,.006,.185)
			a.padded(Vector3(.295*side,y,.0),Vector3(.025,.079,.32),c.darkened(.09),.006,.185)
			for j in 2:
				var points:=[]
				for k in 9:
					points.append(Vector3(-.26+.065*k,y+.013*signf(j-.5)+.003*sin(4.55*k+1.6*i),side*.167))
				a.cord(points,.0016,c.darkened(.26) if j==0 else c.lightened(.105),Vector3.BACK,4)
		for end in [-1,1]:
			var post:=Vector3(.234*side,.0,.172*end)
			a.padded(post,Vector3(.059,.285,.027),Color("#895c3a"),.005)
			for i in 3:
				var p:=post+Vector3(.0,(i-1)*.09,.015*end)
				a.bead(p,.018,HIDE)
				a.bead(p+Vector3.BACK*.003*end,.012,Color("#bf986a"))
	for i in 9:
		var u:=TAU*i/9.
		Flora.garden_leaf(a,Vector3(.141*cos(u),.116,.051*sin(u)),u,.212,.059,.071,LEAF)
	for i in 3:
		peony(a,Vector3(-.204+.126*i,.139+.079*(i%2),.061-.099*(i%2)),.123,Vector3(-.19,1.,.52),i*1.84)
	sprig(a,Vector3(.153,.192,-.027),Vector3(.44,1.,.57),.122,7)
	sprig(a,Vector3(.219,.157,.081),Vector3(.41,.68,1.),.098,5)

static func bouquet(a:Workshop)->void:
	var axis:=Basis(Vector3.BACK,-.344)
	# Tapered kraft paper rolls around the stems; a slightly higher
	# second fold rises on the far side of the bouquet.
	a.turn(Vector3.ZERO,[[-.247,.067,.041],[-.211,.057,.032],[-.111,.036,.027,Color("#714329")],[.038,.106,.075],[.131,.219,.151,Color("#815537")],[.117,.193,.13],[.081,.02,.02]],Color("#a0754a"),28)
	for i in 26:
		var u:=TAU*i/26.
		var v:=u+TAU/26.
		var p:=Vector3(.219*cos(u),.13,.15*sin(u))
		var q:=Vector3(.219*cos(v),.13,.15*sin(v))
		var top:=Vector3(.224*cos(u+.12),.144+.035*cos(u*3.),.155*sin(u+.12))
		a.triangle(p,top,q,Color("#b1895d"))
		a.triangle(top,p,q,Color("#805d41"))
	for i in 7:
		var u:=i*TAU/7.
		var p:=Vector3(.023*cos(u),-.267-.023*sin(3.*u),.016*sin(u))
		a.line(p,Vector3(.019*cos(u),-.194,.017*sin(u)),.011,LEAF)
		Flora.garden_leaf(a,Vector3(.091*cos(u),.098,.071*sin(u)),u,.163,.048,.101,LEAF)
	for i in 4:
		var u:=i*TAU/4.
		peony(a,Vector3(.129*cos(u),.14+.034*sin(2.46*u),.068*sin(u)),.115,Vector3(.58*cos(u),.75,.97*sin(u)+.45),u)
	for i in 4:lavender(a,Vector3(.027*i,.132,.0),1.29,-.151-i*.148)
	peony(a,Vector3(-.064,.197,.018),.124,Vector3(.026,.856,.716),1.7)
	sprig(a,Vector3(.114,.156,.089),Vector3(.35,.64,1.),.089,5)
	for j in 4:
		var p:=Vector3(.019+.048*j,.265+.033*sin(j*4.),.086-.014*j)
		a.line(Vector3(.057,.104,.0),p,.004,LEAF)
		a.daisy(p,.029-.002*(j%2),Color("#cbbea4"),8,j*.62)
	a.turn(Vector3.ZERO,[[-.114,.042,.037],[-.103,.051,.041],[-.081,.056,.046]],RUBY,16)
	a.sweep(0,axis)
	a.bow(Vector3(-.027,-.091,.059),Color("#ed7086"),1.18)

static func violets(a:Workshop)->void:
	var p:=Vector3(.091,.018,-.095)
	a.turn(p,[[-.092,.0001,.0001],[-.092,.095,.088],[-.076,.103,.098],[.052,.124,.116,Color("#79442e")],[.067,.131,.121],[.071,.106,.106],[.06,.0001,.001,OAK]],Color("#a9613b"),24)
	a.rim(p+Vector3.UP*.059,.123,.114,.019,Color("#bb7648"))
	for i in 11:
		var u:=TAU*i/11.
		Flora.garden_leaf(a,p+Vector3(.04*cos(u),.063,.041*sin(u)),u,.137,.055,.066+.042*sin(3.*u),LEAF)
	for j in 6:
		var u:=j*TAU/6.
		a.ball(p+Vector3(.095*cos(u),.105,.075*sin(u)),Vector3(.117,.085,.115),LEAF.darkened(.17))
	for j in 4:
		var u:=j*TAU/4.
		sprig(a,p+Vector3(.078*cos(u),.124+.046*(j%2),.065*sin(u)),Vector3(.49*cos(u),1.,.45*sin(u)),.091,4)

static func daisies(a:Workshop)->void:
	for i in 11:
		var u:=TAU*i/11.
		var v:=Vector3(.119*cos(u),.176+.054*sin(u*3.),.065*sin(u))
		if i>=9:v.x*=.46
		a.line(Vector3(-.026*cos(u),-.136+.034*cos(u*3.4),-.021*sin(u)),v,.009,LEAF.darkened(.05*(i%4)))
		Flora.garden_leaf(a,v*.37,u,.082,.022,.059,LEAF)
		var start:=a.verts.size()
		a.daisy(Vector3.ZERO,.055,Color("#c7baa9"),10,i*.64)
		var dir:=Vector3(.72*cos(u),.72+.35*cos(u*2.),1.+.47*sin(u))
		a.sweep(start,Basis(Quaternion(Vector3.BACK,dir.normalized())),v)
	# Keep the petioles bundled at the lowest crossing.
	a.rim(Vector3(0,-.09,.0),.021,.017,.004,Color("#956a3b"),false,14)
	a.rim(Vector3(0,-.097,.0),.019,.016,.004,Color("#c29956"),false,14)

static func purse(a:Workshop)->void:
	var leather:=Color("#623e29")
	a.turn(Vector3.ZERO,[[-.093,.0002,.0002],[-.086,.072,.054],[-.064,.108,.073],[-.019,.126,.091],[.027,.11,.08],[.064,.066,.049],[.082,.054,.041],[.101,.062,.047],[.15,.095,.075],[.155,.092,.071,LIGHT],[.142,.079,.062],[.098,.041,.034],[.093,.0002,.0002,HIDE]],leather,40)
	for i in a.verts.size():
		var p:Vector3=a.verts[i]
		var t:=atan2(p.x,p.z)
		var pleat:=sin(t*9.-p.y*4.)
		var weight:=smoothstep(.021,.162,p.y)
		p.x*=1.+.139*pleat*weight
		p.z*=1.+.139*pleat*weight
		p.y+=.007*cos(6.*t)*weight
		a.verts[i]=p
		a.colors[i]=a.colors[i].lightened(.159*weight*(1.+pleat))
		a.normals[i]=(a.normals[i]+Vector3(cos(t),0,-sin(t))*.65*cos(t*9.-p.y*4.)*weight).normalized()
	for j in 2:a.rim(Vector3(0,.077+j*.011,0),.059,.05,.007,METAL)
	for s in [-1,1]:
		var points:=[Vector3(0,.085,.053),Vector3(s*.056,.071,.047),Vector3(s*.074,.053,.041),Vector3(s*.101,.029,.035)]
		a.cord(points,.005,METAL)
		a.bead(points[3],.019,LIGHT)
	a.ball(Vector3(.0,.004,.09),Vector3(.108,.109,.032),Color("#c8852a"))
	a.rim(Vector3(.0,.004,.103),.049,.049,.006,LIGHT,true)
	a.daisy(Vector3(0,.004,.105),.032,LIGHT,6)

# Fold the route and region markings with the map. All paths are in the
# same crease coordinate system as the paper so a turn never splits them.
static func map_leaf(a:Workshop)->void:
	for page in 3:
		var first:=a.verts.size()
		a.shape("box",Vector3.ZERO,Vector3(.096,.291,.004),Color("#caba97"))
		a.shape("box",Vector3(0,.002,.003),Vector3(.089,.259,.002),Color("#ac9162"))
		for i in 6:
			var p:=Vector3(.015*sin(3.21*i+page),.103-.041*i,.004)
			a.ball(p,Vector3(.051+.008*cos(i),.053,.002),Color("#84905b") if i%2 else Color("#99865d"),i*.73)
		var road:=[]
		var route:=[]
		for j in 10:
			road.append(Vector3(.029*sin(j*.64+page),.12-.026*j,.006))
			route.append(Vector3((j-4.5)*.01,-.032+.097*cos((j+9*page)*.34),.006))
		a.cord(road,.0034,Color("#6f9fa2"),Vector3.BACK,5)
		a.cord(route,.0027,CREAM,Vector3.BACK,5)
		for j in [1,4,8]:a.bead(route[j],.009,Color("#ad582e"))
		for j in 2:a.line(Vector3(-.039,.137-j*.271,.004),Vector3(.039,.137-j*.271,.004),.003,WOOD)
		a.sweep(first,Basis(Vector3.UP,.382 if page%2 else -.382),Vector3(.044+.089*page,0,0))
	# Tilt the lower paper edge away from the driver's forearm.
	a.sweep(0,Basis(Vector3.RIGHT,-.21)*Basis(Vector3.BACK,-.24),Vector3(-.203,.053,.001))

static func preserves(a:Workshop)->void:
	var jam:=Color("#6a112b")
	var glass:=Color("#e79b8d")
	# Place the cherries behind the glass by carrying their colour
	# around a smooth cylindrical wall. The outside stays perfectly round.
	var profile:=[[-.103,.0001,.0001],[-.102,.098,.098,glass],[-.096,.111,.111]]
	for row in 19:profile.append([-.081+.008*row,.119,.119])
	profile.append_array([[.077,.107,.107],[.089,.099,.099],[.102,.101,.101],[.104,.001,.001]])
	a.turn(Vector3.ZERO,profile,jam,72)
	for i in range(72*3,72*22):
		var p:Vector3=a.verts[i]
		var angle:=atan2(p.x,p.z)
		var hue:=jam.darkened(.17)
		for j in 3:
			var u:=angle*11./TAU+.57*j
			var x:=(u-roundf(u))*2.4
			var z:=(p.y+.054-.048*j-.006*sin(4.3*roundf(u)+j))/.024
			var cherry:=Color("#a72538").lerp(Color("#74112d"),.35+.24*sin(roundf(u)+j))
			var light:=1.-smoothstep(.0,.56,Vector2(x+.29,z-.28).length())
			var depth:=1.-smoothstep(.58,1.08,Vector2(x,z).length())
			hue=hue.lerp(cherry.lightened(.39*light+.042*z),depth)
		a.colors[i]=hue.lerp(glass,.073*absf(sin(angle*3.)))
	for y in [-.092,-.083,.059]:
		a.rim(Vector3(0,y,0),.114,.114,.0036,glass)
	var lid:=a.verts.size()
	a.turn(Vector3.ZERO,[[.064,.128,.128],[.078,.131,.131],[.102,.11,.11],[.133,.118,.118],[.149,.103,.103],[.154,.001,.001]],IVORY,48)
	for i in range(lid,a.verts.size()):
		var p:Vector3=a.verts[i]
		var u:=atan2(p.x,p.z)
		var w:=1.-smoothstep(.073,.124,p.y)
		p.y+=w*.014*sin(11.*u)
		p.x*=1.+w*.053*cos(11.*u)
		p.z*=1.+w*.053*cos(11.*u)
		a.colors[i]=Color("#c8af97").darkened(.19*w*(1.-cos(11.*u)))
		a.verts[i]=p
	a.rim(Vector3.UP*.096,.12,.12,.008,Color("#bd7137"))
	a.bow(Vector3(.033,.098,.118),METAL,.54)
	for s in [-1,1]:
		a.ball(Vector3(s*.09,.0,.079),Vector3(.007,.112,.006),glass)
		a.bead(Vector3(s*.09,.046,.079),.014,IVORY)

static func comb(a:Workshop)->void:
	var wax:=Color("#ca9133")
	var amber:=Color("#a74c0d")
	a.padded(Vector3.ZERO,Vector3(.359,.202,.03),amber,.004,.23)
	# Two bevels per hexagon catch light around the recessed amber centre.
	for j in 5:
		for i in (9 if j%2==0 else 8):
			var x:float=.0374*(i-(4. if j%2==0 else 3.5))
			var y:float=(j-2)*.0324
			var start:=a.verts.size()
			var honey:=amber.lerp(Color("#e98712"),.37+.33*sin(8.49*i+3.99*j))
			a.turn(Vector3.ZERO,[[.014,.0216,.0216],[.024,.0214,.0214,wax],[.025,.0181,.0181,Color("#e9b55b")],[.017,.0146,.0146,honey],[.016,.0001,.0001,honey]],wax,6)
			a.sweep(start,Basis(Vector3.RIGHT,PI*.5)*Basis(Vector3.UP,PI/6.),Vector3(x,y,0))
	for s in [-1,1]:
		a.padded(Vector3(s*.183,.0,.0),Vector3(.035,.232,.053),Color("#76482a"),.006)
		a.padded(Vector3(.0,s*.105,.0),Vector3(.403,.033,.059),Color("#89532d"),.006)
		for face in [-1,1]:
			for side in [-1,1]:
				a.bead(Vector3(side*.176,s*.105,face*.03),.009,HIDE)
			a.line(Vector3(-.149,s*.111,.03*face),Vector3(.149,s*.111,.03*face),.003,LIGHT)

static func perfume(a:Workshop)->void:
	var tint:=Color("#8b376f")
	var pink:=Color("#d68fa9")
	a.turn(Vector3(0,.049,0),[[-.067,.001,.001],[-.061,.042,.038,pink],[-.053,.056,.048],[-.027,.073,.061,pink],[.014,.076,.064,tint],[.041,.059,.053,pink],[.062,.026,.025],[.064,.017,.017]],tint,20)
	a.rim(Vector3.UP*.013,.067,.058,.004,METAL)
	a.cord([Vector3(-.054,.031,.042),Vector3(-.055,.046,.043),Vector3(-.051,.062,.047),Vector3(-.042,.078,.045)],.0026,Color("#fbd4da"))
	a.bead(Vector3(-.038,.083,.045),.009,IVORY)
	a.turn(Vector3.ZERO,[[.102,.033,.033],[.109,.035,.035],[.116,.024,.024],[.137,.023,.023],[.144,.031,.031,LIGHT]],METAL,16)
	var stopper:=a.verts.size()
	a.turn(Vector3.ZERO,[[.14,.017,.017],[.166,.047,.047],[.177,.043,.043,CREAM],[.194,.024,.024],[.197,.002,.002,IVORY]],Color("#dab8ff"),9)
	for i in range(stopper,a.verts.size()):
		a.colors[i]=[Color("#b076b9"),Color("#e7b6ff"),Color("#b8c5fb"),CREAM][(i%9)%4]
	a.rim(Vector3.UP*.168,.045,.045,.0032,CREAM)
	a.bead(Vector3(-.018,.178,.038),.012,CREAM)
	a.sweep(0,Basis.from_scale(Vector3(.9,.95,.9)))

static func shears(a:Workshop)->void:
	var start:=a.verts.size()
	for s in [-1,1]:
		# One handle rests behind the wrist, the other in the
		# crook of the fingers. Both meet at the cutting pivot.
		var points:=[Vector3(s*.045,-.083,-.070*s-.029),Vector3(s*.025,-.021,-.028*s-.011),Vector3(s*.014,.019,-.015*s-.004),Vector3(.0,.078,0)]
		a.cord(points,.016,Color("#287c81"))
		a.bead(points[0],.033,Color("#286771"))
		var silver:=Color("#dedfda") if s<0 else Color("#8f9493")
		# The cutting edge shares the blade profile even near its point.
		var cutting:=[]
		for row in [[.079,.004],[.104,.014],[.144,.023],[.165,.019],[.207,.0002]]:
			var f:float=(row[0]-.079)/.128
			cutting.append(Vector3(s*(.026*sin(PI*f)+.018*f-row[1]*.83),row[0],.003))
		a.cord(cutting,.0029,CREAM)
		var first:=a.verts.size()
		a.turn(Vector3.ZERO,[[.079,.004,.005],[.104,.014,.006],[.144,.023,.007],[.165,.019,.005],[.207,.0002,.0002,CREAM]],silver,10)
		for j in range(first,a.verts.size()):
			var p:Vector3=a.verts[j]
			p.x+=s*(.026*sin(PI*(p.y-.079)/.128)+.018*(p.y-.079)/.128)
			a.verts[j]=p
	a.ball(Vector3(0,.079,0),Vector3(.061,.06,.034),METAL)
	a.bead(Vector3(0,.079,.018),.022,LIGHT)
	a.sweep(start,Basis(Vector3.BACK,-.277))

static func letter(a:Workshop)->void:
	var ivory:=Color("#d0b38f")
	var p:=Vector3(.09,.033,.0)
	a.padded(p,Vector3(.228,.143,.012),ivory,.003,.119)
	for side in [-1,1]:
		var upper:=p+Vector3(.111*side,.066,.007)
		var lower:=p+Vector3(.111*side,-.068,.007)
		a.line(lower,p+Vector3(0,.01,.007),.004,Color("#c9916b"))
		a.line(upper,p+Vector3(0,-.013,.007),.006,Color("#bb8157"))
		a.line(upper,p+Vector3(0,-.009,.008),.004,CREAM)
	a.ball(p+Vector3(.0,-.009,.011),Vector3(.057,.053,.012),Color("#a4302a"))
	a.rim(p+Vector3(.0,-.009,.016),.021,.021,.004,Color("#df5353"),true,16)
	a.daisy(p+Vector3(.0,-.009,.018),.013,Color("#eb7457"),6)
	a.sweep(0,Basis(Vector3.BACK,.36))

static func cake(a:Workshop)->void:
	var honey:=Color("#9a5c2e")
	var cream:=Color("#c8af97")
	var lip:=Color("#c4904e")
	a.turn(Vector3.ZERO,[[.0,.001,.001],[.0,.097,.097],[.01,.108,.108],[.023,.197,.197],[.034,.201,.201,lip],[.04,.186,.186],[.035,.001,.001]],Color("#855023"),36)
	a.rim(Vector3.UP*.034,.202,.202,.006,lip)
	a.turn(Vector3.ZERO,[[.037,.139,.139],[.044,.155,.155],[.097,.151,.151],[.146,.149,.149,Color("#843225")],[.181,.153,.153],[.198,.138,.138],[.20,.001,.001]],honey,36)
	for i in 2:
		var y:=.072+i*.051
		a.turn(Vector3.UP*y,[[-.009,.151,.151],[-.008,.154,.154],[.008,.154,.154],[.009,.151,.151]],Color("#bb8a63") if i==0 else Color("#932639"),36)
		a.rim(Vector3.UP*(y-.009),.154,.154,.004,Color("#762530"))
	# Round the lower edge of the icing between the piped rosettes.
	var frosting:=a.verts.size()
	a.turn(Vector3.ZERO,[[.165,.151,.151],[.15,.158,.158],[.15,.163,.163],[.16,.168,.168],[.186,.166,.166],[.202,.147,.147],[.204,.001,.001]],IVORY,144)
	for i in range(frosting,a.verts.size()):
		var p:Vector3=a.verts[i]
		var angle:=atan2(p.x,p.z)
		var fold:=cos(12.*angle)
		p.y-=(1.-smoothstep(.15,.193,p.y))*(.012+.019*fold)
		a.verts[i]=p
		var ridge:=.42+.37*fold+.17*sin(24.*angle)
		a.colors[i]=Color("#a87859").lerp(cream,ridge).darkened(.14*(1.-smoothstep(.115,.159,p.y)))
	for i in 12:
		var u:=TAU*i/12.
		var p:=Vector3(cos(u)*.111,.198,sin(u)*.111)
		if i%2:
			a.turn(p,[[.0,.022,.022,Color("#671523")],[.019,.034,.034],[.043,.031,.031,Color("#b73940")],[.064,.019,.019],[.072,.002,.002]],Color("#922036"),12)
			for k in 5:
				var v:=k*TAU/5.
				a.bead(p+Vector3(.032*cos(v),.03,.032*sin(v)),.0046,LIGHT)
			a.bead(p+Vector3(.013,.052,.019),.011,Color("#f68f86"))
		else:
			for k in 5:
				var v:=k*TAU/5.
				a.ball(p+Vector3(.016*cos(v),.024,.016*sin(v)),Vector3(.052,.073,.054),cream.darkened(.06+.059*sin(v*2.)),.41*cos(v))
	for i in 7:
		var p:=Vector3(cos(i*2.39)*.045,.22+.003*i,sin(i*2.39)*.045)
		a.ball(p,Vector3(.054,.048,.057),RUBY.darkened(.23) if i%2 else Color("#5d405f"))
		Flora.garden_leaf(a,p,i*.85,.066,.019,.057,LEAF)
	# A raised centre of small berries, pale piping and a twin
	# mint leaf make the top legible above the baker's hand.
	for i in 6:
		var u:=i*TAU/6.
		var p:=Vector3(cos(u)*.054,.253+.009*sin(u*3.),sin(u)*.05)
		a.ball(p,Vector3(.053,.056,.053),Color("#961e2b") if i%2 else Color("#47375d"))
		a.bead(p+Vector3(-.012,.018,.012),.009,Color("#ffd7bc"))
		a.bead(Vector3(cos(u)*.154,.13,sin(u)*.154),.017,Color("#761926"))
	a.ball(Vector3(.0,.279,.0),Vector3(.078,.071,.074),Color("#952338"))
	a.bead(Vector3(-.019,.303,.02),.013,Color("#fee7bc"))
	Flora.garden_leaf(a,Vector3(-.01,.298,.0),.43,.055,.017,.041,LEAF)
	Flora.garden_leaf(a,Vector3(-.01,.298,.0),3.12,.052,.016,.045,LEAF)
	for i in 36:
		var u:=TAU*i/36.
		a.bead(Vector3(.152*cos(u),.053,.152*sin(u)),.018,cream)
	# Pipe a second flourish on the left of the berry crown.
	for i in 4:
		var theta:=TAU*i/4.
		var p:=Vector3(-.072+.019*cos(theta),.255+.024*i/3.,.01+.019*sin(theta))
		a.ball(p,Vector3(.049,.061,.047),cream,.45*cos(theta))
	a.ball(Vector3(-.072,.308,.011),Vector3(.058,.055,.06),Color("#a32f3f"))
	a.bead(Vector3(-.089,.321,.031),.008,Color("#ffdca1"))
	a.sweep(0,Basis.from_scale(Vector3(1.19,1.197,1.16)),Vector3(-.075,.012,0))

# The clear canopy is a separate translucent surface; its stitched hem,
# spokes and wooden handle stay in the opaque batch. The shaft leans back
# so the arc clears the head on both the profile and front views.
static func umbrella(a:Workshop)->void:
	var cover:=Workshop.new()
	var frame:=Basis.from_euler(Vector3(-.57,.0,.203))
	var top:=.829
	var pole:=Color("#73502b")
	# A crook at the crown brings the grip in front of the shoulder,
	# leaving room for the ponytail below the off-centre canopy.
	var shaft:=Vector3(-.125,.568,.245)
	var crook:=[Vector3.ZERO,shaft,Vector3(-.119,.61,.251),Vector3(-.109,.649,.244),Vector3(-.097,.681,.227),Vector3(-.081,.707,.201),Vector3(-.058,.726,.163),Vector3(-.023,.741,.079),Vector3(0,.743,.0)]
	a.cord(crook,.0067,pole,Vector3.RIGHT,8)
	a.line(Vector3.UP*.743,Vector3.UP*(top+.047),.012,pole)
	a.turn(Vector3.UP*top,[[-.012,.013,.013],[-.001,.032,.032],[.009,.028,.028],[.016,.009,.009],[.034,.006,.006]],METAL,16)
	a.line(shaft*.079,shaft*.198,.021,METAL)
	a.bead(shaft*.96,.018,LIGHT)
	a.bead(crook[8],.038,METAL)
	var handle:=[Vector3.UP*.072,Vector3.DOWN*.106]
	for i in 14:
		var u:float=(i+1)*PI/14.
		handle.append(Vector3(.041*cos(u)-.041,-.106-.041*sin(u),0.))
	var grip:=a.verts.size()
	a.cord(handle,.014,WOOD)
	a.bead(handle.back(),.035,METAL)
	a.sweep(grip,Basis(Quaternion(Vector3.UP,shaft.normalized())))
	a.bead(Vector3.UP*(top+.047),.03,LIGHT)
	var border:=[]
	var count:=10
	const PANELS:=8
	const STEPS:=14
	var width:=count*PANELS
	for j in STEPS+1:
		var t:=1.-j/float(STEPS)
		var r:=.392*sin(t*1.38)/sin(1.38)+.0001
		var h:=top-.3312*(1.-cos(t*1.38))/(1.-cos(1.38))
		for k in width:
			var u:=TAU*k/width
			var edge:=.5-.5*cos(u*count)
			var radial:=Vector3(cos(u),0,sin(u))
			# Let the windward panel fall over the ponytail and open
			# the opposite side to leave room for the lifted face.
			var dip:=.165*smoothstep(-.235,.62,-radial.x)
			var lift:=.125*smoothstep(.15,.83,radial.x)
			var reach:=1.+.121*smoothstep(-.18,.87,radial.x)+.137*smoothstep(.23,.71,-radial.x)
			var rise:=(lift-dip)*t*t-.066*smoothstep(.43,1.,radial.z)*t*maxf(0.,1.-absf(radial.x+.13))
			var v:=radial*r*reach*(1.-.031*t*edge)+Vector3.UP*(h+rise+.018*t*t*edge)
			var normal:=Vector3.UP*cos(t*1.38)+radial*sin(t*1.38)
			var tint:=Color("#6692c5").lerp(Color("#b1c8e8"),.55*t+.094*edge)
			cover.vertex(v,normal,tint)
			if j==0:border.append(v)
		if j:cover.bridge(cover.verts.size()-2*width,width)
	# Derive the lighting from the asymmetric dome. At the top, both
	# tangents converge in the ferrule, so keep its axial normal.
	for j in STEPS:
		for k in width:
			var index:int=j*width+k
			var across:Vector3=cover.verts[j*width+(k+1)%width]-cover.verts[j*width+posmod(k-1,width)]
			var along:Vector3=cover.verts[index+width]-cover.verts[maxi(0,j-1)*width+k]
			cover.normals[index]=along.cross(across).normalized()
	a.cord(border,.0042,IVORY,Vector3.UP,6,true)
	for i in count:
		var rib:=[]
		for j in STEPS+1:
			var at:int=j*width+i*PANELS
			rib.append(cover.verts[at]-cover.normals[at]*.0028)
		a.cord(rib,.0035,Color("#d0b38c"),Vector3(-sin(TAU*i/count),0,cos(TAU*i/count)),6)
		a.bead(rib[0],.017,LIGHT)
		a.line(Vector3.UP*.743,rib[8],.0035,Color("#b89052"))
		a.bead(rib[8],.012,Color("#ac844a"))
		for k in 2:
			var j:=width*(2+5*k+i%3)+i*PANELS+2+k+i%3
			var p:=cover.verts[j]+cover.normals[j]*.0004
			a.ball(p,Vector3(.006,.009,.006),Color("#96b5d5"))
	a.sweep(0,frame)
	cover.sweep(0,frame)
	var sheet:=cover.finish()
	var film:=StandardMaterial3D.new()
	film.vertex_color_use_as_albedo=true
	film.vertex_color_is_srgb=true
	film.albedo_color=Color(.86,.94,1.,.441)
	film.roughness=.29
	film.cull_mode=BaseMaterial3D.CULL_DISABLED
	film.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	sheet.surface_set_material(0,film)
	cache["canopy"]=sheet

static func book(a:Workshop)->void:
	for side in [-1,1]:
		var first:=a.verts.size()
		var p:=Vector3(.074*side,0,0)
		var linen:=Color("#927d63")
		a.padded(p,Vector3(.152,.217,.022),IVORY,.003)
		a.padded(p+Vector3.BACK*.015,Vector3(.154,.226,.011),linen,.004)
		for j in 4:
			var start:=a.verts.size()
			a.shape("box",p+Vector3.UP*(j%2*.001),Vector3(.148,.211,.003),CREAM if j%2 else IVORY)
			a.sweep(start,Basis(Vector3.UP,.052*side*(j+1)))
		if side==1:
			var c:=p+Vector3(.0,.032,.025)
			a.line(c,c+Vector3(-.012,-.083,0),.006,LEAF)
			a.ball(c+Vector3(-.023,-.043,.0),Vector3(.013,.047,.006),LEAF,.82)
			a.ball(c+Vector3(.009,-.058,.0),Vector3(.018,.049,.004),LEAF,-.96)
			a.daisy(c,.043,ROSE,7)
			a.line(p+Vector3(-.047,-.077,.025),p+Vector3(.047,-.077,.025),.004,HIDE)
			a.line(p+Vector3(-.031,-.084,.025),p+Vector3(.031,-.084,.025),.003,WOOD)
		else:
			for j in 2:a.line(p+Vector3(-.056,.092-j*.184,.022),p+Vector3(.056,.092-j*.184,.022),.005,METAL)
		# Paired flyleaves catch the light beyond the covers.
		for j in 3:
			var leaf_start:=a.verts.size()
			a.shape("box",p+Vector3(.0,.009*j,-.012),Vector3(.144,.219,.003),IVORY.darkened(.07*j))
			a.sweep(leaf_start,Basis(Vector3.UP,side*(.205+.123*j)))
		a.sweep(first,Basis(Vector3.UP,side*.455))
	a.line(Vector3(0,-.115,.012),Vector3(0,.115,.012),.029,Color("#9a6942"))
	for y in [-.076,.076]:a.rim(Vector3(0,y,.012),.016,.016,.003,METAL)
	a.line(Vector3(.015,-.094,-.008),Vector3(.036,-.151,-.009),.009,RUBY)
	a.sweep(0,Basis.from_scale(Vector3(1.18,1.16,1.)),Vector3(.0,.015,.047))

static func case_model(a:Workshop)->void:
	var p:=Vector3(0,-.228,.0)
	var strap:=Color("#40291f")
	var brass:=Color("#a27546")
	a.padded(p,Vector3(.394,.294,.164),Color("#51372a"),.029,.249)
	a.padded(p+Vector3.UP*.021,Vector3(.381,.182,.183),Color("#684532"),.018,.208)
	for side in [-1,1]:
		a.padded(p+Vector3.RIGHT*side*.141,Vector3(.031,.305,.187),strap,.011)
		for face in [-1,1]:
			var q:=p+Vector3(.141*side,.036,.097*face)
			a.padded(q,Vector3(.047,.063,.012),brass,.004)
			a.padded(q+Vector3(0,0,.007*face),Vector3(.032,.036,.009),strap,.003)
			a.bead(q+Vector3(.0,.0,.013*face),.018,LIGHT)
			for j in [-1,1]:
				var corner:=p+Vector3(side*.164,j*.117,.072*face)
				a.padded(corner,Vector3(.065,.067,.033),Color("#5d3f2a"),.009)
				a.bead(corner+Vector3(.0,.0,.017*face),.014,brass)
		a.padded(Vector3(side*.077,-.076,.0),Vector3(.037,.028,.064),brass)
	a.cord([Vector3(-.076,-.084,0),Vector3(-.076,-.026,0),Vector3(-.056,.0,.0),Vector3(.056,.0,.0),Vector3(.076,-.026,0),Vector3(.076,-.084,0)],.017,strap)
	var c:=p+Vector3(.011,-.003,.094)
	var inlay:=Color("#b49069")
	a.ball(c,Vector3(.119,.061,.013),inlay)
	a.triangle(c-Vector3.RIGHT*.02,c+Vector3(-.093,-.035,.0),c+Vector3(-.093,.035,.0),inlay)
	a.bead(c+Vector3(.033,.009,.006),.008,NAVY)

static func helmet(a:Workshop)->void:
	var start:=a.verts.size()
	var p:=Vector3(.0,.0,.0)
	# Tapered vents cut into the foam liner. Leave the leading edge and
	# the sides solid so the shell still reads as a helmet when carried.
	var foam:=Color("#313440")
	var shell:=Color("#ece8dc")
	a.turn(p,[[-.062,.14,.093],[-.038,.144,.09],[.016,.138,.076],[.072,.106,.064],[.087,.049,.036],[.091,.001,.001]],foam,28)
	var sections:=[[-.26,.0],[-.17,.0],[-.153,.0],[-.133,-.008],[-.108,-.021],[.108,-.021],[.133,-.008],[.153,.0],[.17,.0],[.26,.0]]
	for i in 6:
		var u:float=(i-2.5)*.52
		for j in 23:
			var t:=PI*j/22.
			var bore:=smoothstep(.63,.94,sin(t)-.107*cos(t))
			if i in [0,5]:bore=.0
			for k in sections.size():
				var offset:float=sections[k][0]
				var angle:=u+offset*(1. if k in [0,9] else .178+.61*bore)+.062*signf(u)*bore*sin(t*2.)*sin(PI*k/9.)
				var crown:float=sections[k][1]*bore
				var outward:=Vector3(cos(t),sin(t)*cos(angle),sin(t)*sin(angle))
				var tangent:=Vector3(.0,-sin(angle),cos(angle))
				var v:=Vector3(.175*outward.x,.164*outward.y-.032,.124*outward.z)+outward*crown
				var slope:=signf(offset)*(.82 if k in [2,3,6,7] else .0)*bore
				var color:=shell.lerp(foam,smoothstep(.03,.46,bore)*(1. if k in [3,4,5,6] else .0))
				if i in [0,5]:
					color=shell.darkened(.151*(1.-sin(t)))
				a.vertex(v,outward-tangent*slope,color)
				if k and j:
					var v0:=a.verts.size()-1
					a.indices.append_array(PackedInt32Array([v0-11,v0-10,v0-1,v0-10,v0,v0-1]))
	# An open padded liner meets the shell along the lower lip.
	# Its inside wall is wound toward the head.
	var pad:=foam.darkened(.55)
	a.turn(p,[[.075,.001,.001,pad],[.061,.093,.05,pad],[.008,.123,.068,pad],
		[-.045,.133,.08,pad],[-.059,.118,.074,pad],[-.068,.129,.084],
		[-.068,.142,.094],[-.063,.17,.117],[-.052,.172,.12],[-.03,.175,.125],
		[-.029,.15,.1],[-.055,.141,.095]],foam,32)
	a.rim(Vector3.DOWN*.038,.174,.124,.004,Color("#676772"))
	for s in [-1,1]:
		var pin:=Vector3(.117*s,-.049,.09)
		a.bead(pin,.021,Color("#97836a"))
		var yoke:=Vector3(.098*s,-.109,.089)
		a.cord([pin,Vector3(.105*s,-.098,.089),yoke,Vector3(.052*s,-.146,.089),Vector3(.015*s,-.158,.085)],.009,foam)
		a.cord([Vector3(.115*s,-.056,-.081),Vector3(.11*s,-.086,-.041),yoke],.007,foam)
		a.bead(yoke,.023,Color("#454958"))
	a.padded(Vector3(0,-.157,.085),Vector3(.047,.024,.021),foam)
	a.padded(Vector3(-.008,-.157,.094),Vector3(.024,.014,.006),Color("#a43b34"))
	a.sweep(start,Basis.from_euler(Vector3(.68,.155,-.36)),Vector3(-.077,.117,.077))

static func cane(a:Workshop)->void:
	var walnut:=Color("#74341f")
	a.turn(Vector3.ZERO,[[-.838,.001,.001],[-.838,.016,.016,HIDE],[-.811,.016,.016,METAL],[-.805,.011,.011],[-.091,.018,.018],[-.081,.023,.023,LIGHT],[-.053,.023,.023,METAL],[-.042,.018,.018],[.006,.022,.022]],walnut,16)
	a.cord([Vector3(.075,.0,.0),Vector3(.02,.009,.0),Vector3(-.023,.009,.0),Vector3(-.054,-.006,.0),Vector3(-.063,-.029,.0),Vector3(-.053,-.049,.0)],.022,METAL)
	a.bead(Vector3(.075,.0,.0),.048,LIGHT)
	a.bead(Vector3(-.053,-.049,.0),.044,LIGHT)
	for j in 3:a.rim(Vector3(0,-.052-.012*j,.0),.023,.023,.003,HIDE)

# Seasonal inserts share the backpack's cut-flower frame, just like
# BasketPeonies.arrangement(). The bee floats in the farmer's root frame.
static func garnish(slot:int)->Node3D:
	var root:=Node3D.new()
	root.name="HoneyBee" if slot==21 else "SeasonalStems"
	var key:="garnish_%d"%slot
	if not cache.has(key):
		var a:=Workshop.new()
		if slot==21:bee(a)
		else:stems(a,slot==20)
		Finish.finish(a,slot,Finish.FLOWERS)
		cache[key]=a.finish()
	var mesh:=MeshInstance3D.new()
	mesh.mesh=cache[key]
	root.add_child(mesh)
	return root

static func bee(a:Workshop)->void:
	var gold:=Color("#d3992e")
	var brown:=Color("#533427")
	a.turn(Vector3.ZERO,[[-.038,.001,.001,brown],[-.029,.014,.014,brown],[-.022,.019,.019,gold],[-.014,.021,.021,gold],[-.013,.021,.021,brown],[-.005,.022,.022,brown],[-.004,.022,.022,gold],[.004,.021,.021,gold],[.005,.021,.021,brown],[.012,.018,.018,brown],[.013,.018,.018,gold],[.023,.014,.014,gold],[.029,.001,.001]],gold,16)
	a.sweep(0,Basis(Vector3.BACK,PI*.5))
	a.ball(Vector3(-.028,.002,0),Vector3(.033,.039,.037),Color("#734829"))
	for side in [-1,1]:
		var antenna:=Vector3(-.055,.019,side*.014)
		a.line(Vector3(-.033,.009,.006*side),antenna,.002,brown)
		a.bead(antenna,.005,brown)
		var tip:=Vector3(.017+.015*side,.038,.019*side)
		a.ball(tip,Vector3(.027,.062,.014),Color("#d0e7f2"),-.43-.38*side)
		a.line(Vector3(.003,.015,.002*side),tip+Vector3(.006,.011,.003),.003,Color("#a7c3d6"))
		a.bead(Vector3(-.036,.006,side*.013),.012,Color("#15111b"))
		a.bead(Vector3(-.038,.008,side*.017),.005,IVORY)
	for j in 3:
		a.line(Vector3(-.021+j*.013,-.009,.0),Vector3(-.027+j*.018,-.029,.006),.0034,brown)

	# Keep the wings clear of the veil on both sides of the turntable.
	a.sweep(0,Basis(Vector3.BACK,-.08),Vector3(.394,1.357,.307))

static func stems(a:Workshop,sakura:bool)->void:
	var green:=Color("#48672d")
	for i in 12:
		var u:=i*TAU/12.
		var p:=Vector3(.149*cos(u),1.348,-.264+.053*sin(u))
		a.ball(p,Vector3(.123,.101,.099),green)
		Peonies.leaves(a,p,u,.057)
	for i in (12 if sakura else 9):
		var x:float=(i%5-2)*.098
		if i>=5:x+=.05
		var p:=Vector3(x,1.319,-.221-.117*floorf(i/5.))
		if i>=9:
			x=.091+.037*(i-9)
			p=Vector3(x,1.309,-.193-.021*(i-9))
		var height:float=(.157 if sakura else .091)+.042*sin(2.4*i)
		if absf(x)<.096:height*=.82
		var side:=signf(x+.014)
		var tip:=p+Vector3(side*.034,height,-.029)
		if sakura and x>.16:
			tip.x+=.042
			tip.y-=.076
		if sakura and x>.09 and i>4:
			tip.x+=.04
			tip.y+=.011
		if i>=9:
			tip=p+Vector3(.09,.131-.034*(i-9),.012)
		var pivot:=p.lerp(tip,.51)+Vector3(-.009*side,.018,.0)
		var stem:=OAK if sakura else green
		a.cord([p,pivot,tip],.006,stem,Vector3.BACK,5)
		for j in (3 if sakura else 2):
			# Branches start on the bent stalk, including the low buds.
			var q:=tip.lerp(pivot,clampf(.021*j/maxf(.001,tip.distance_to(pivot)),.0,1.))
			var azimuth:=i*2.39+2.10*j
			var v:=Vector3(cos(azimuth),.52,sin(azimuth))
			var center:=q+v*(.049 if j else .027)
			if absf(x)<.09 and p.z>-.25:center.z-=.046
			a.line(q,center,.006,stem)
			Flora.garden_leaf(a,q,azimuth+.5,.067,.022,.031,green)
			var start:=a.verts.size()
			if sakura:
				if j==2:
					a.ball(Vector3.ZERO,Vector3(.029,.04,.031),Color("#ff8faa"))
				else:
					a.blossom(.056-.009*j,Color("#fd779f").lerp(Color("#ffc0c5"),.31*(i%3)),5,azimuth)
			else:a.blossom(.054-.007*j,CREAM,7,azimuth)
			a.sweep(start,Basis(Quaternion(Vector3.BACK,v.normalized())),center)
