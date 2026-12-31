extends RefCounted
## Procedural florist's kit. Everything, including the underside of an open
## bloom, is built in world space. No surface has to face the camera.
const PAINT=preload("res://shaders/petal28.gdshader")
const WOOD:=.08
const BLADE:=.32
const PETAL:=.60
const WAX:=.94
const LEAF0:=Color("#215239")
const LEAF1:=Color("#548039")
const TIP:=Color("#a1b950")
const YELLOW:=Color("#ffb41d")
const CREAM:=Color("#fff4b1")
const PALE:=Color("#ffe1ba")
const RUSSET:=Color("#843d21")
const STALK:=Color("#739139")
const PINK:=Color("#f23268")
const PLUM:=Color("#9751d4")
const RED:=Color("#f7351e")
static var dyes:={}
var verts:=PackedVector3Array()
var ink:=PackedColorArray()
var normals:=PackedVector3Array()
var uv:=PackedVector2Array()
var anchors:=PackedVector2Array()
var ids:=PackedInt32Array()
var hinge:=Vector3.ZERO
# 0 portable/picked produce, 1 live beds, 2 close study.
var quality:=1

static func paint(breeze:float)->ShaderMaterial:
	if not dyes.has(breeze):
		var m:=ShaderMaterial.new()
		m.shader=PAINT
		m.set_shader_parameter("breeze",breeze)
		dyes[breeze]=m
	return dyes[breeze]

func bake(width:float=0.,breeze:=.0)->ArrayMesh:
	if width>0.:
		var low:=verts[0]
		var high:=low
		for p in verts:
			low=low.min(p)
			high=high.max(p)
		var center:=(low+high)*.5
		center.y=low.y
		var scale:=width/maxf(.001,maxf(high.x-low.x,high.z-low.z))
		verts=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale),-center*scale)*verts
		for j in anchors.size():anchors[j]*=scale
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_COLOR]=ink
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=anchors
	arrays[Mesh.ARRAY_TEX_UV2]=uv
	arrays[Mesh.ARRAY_INDEX]=ids
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,paint(breeze))
	return mesh

func point(p:Vector3,n:Vector3,col:Color,kind:float,u:=.0,v:=.0)->void:
	verts.append(p)
	ink.append(Color(col,kind))
	normals.append(n.normalized() if n.length_squared()>.0000001 else Vector3.UP)
	uv.append(Vector2(u,v))
	anchors.append(Vector2(p.x-hinge.x,p.z-hinge.z) if kind==PETAL else Vector2.ZERO)

func tri(a:int,b:int,c:int)->void:
	ids.append(a)
	ids.append(b)
	ids.append(c)

func quad(i:int,w:int)->void:
	tri(i,i+w,i+1)
	tri(i+1,i+w,i+w+1)

static func axis(a:float)->Vector3:
	return Vector3(cos(a),0,sin(a))

static func aim(direction:Vector3)->Basis:
	return Basis(Quaternion(Vector3.UP,direction.normalized()))

func branch(p:Vector3,end:Vector3,r0:float,r1:float,hue:Color,n:=6,kind:=WOOD)->void:
	var v:=end-p
	if v.length_squared()<.000001:return
	var b:=aim(v)
	var start:=verts.size()
	for j in n:
		var d:=b*axis(TAU*j/n)
		var normal:=d+b.y*(r0-r1)/v.length()
		var color:=hue.lightened(.034*(j%3))
		point(p+d*r0,normal,color.darkened(.24),kind,float(j)/n,0.)
		point(end+d*r1,normal,color,kind,float(j)/n,1.)
	for j in n:
		var k:=start+j*2
		var m:=start+((j+1)%n)*2
		tri(k,m,k+1)
		tri(m,m+1,k+1)

func bead(center:Vector3,r:Vector3,hue:Color,n:=6,m:=3,b:=Basis.IDENTITY,kind:=WAX,top:=Color.TRANSPARENT)->void:
	var a:=verts.size()
	var crown:=hue.lightened(.205) if top.a==0. else top
	point(center-b.y*r.y,-b.y,hue.darkened(.37),kind)
	for j in range(1,m):
		var t:=float(j)/m
		var rise:=-cos(PI*t)
		var radius:=sin(PI*t)
		for i in n:
			var u:=float(i)/n
			var d:=axis(TAU*u)*radius+Vector3.UP*rise
			var dye:=hue.darkened(.283).lerp(hue,smoothstep(.0,.516,t))
			point(center+b*(r*d),b*(d/r),dye.lerp(crown,smoothstep(.45,1.,t)),kind,u,t)
	point(center+b.y*r.y,b.y,crown,kind,0.,1.)
	for i in n:
		var k:=a+i+1
		var h:=a+1+(i+1)%n
		tri(a,h,k)
		for j in range(1,m-1):
			tri(k,h,k+n)
			tri(k+n,h,h+n)
			k+=n
			h+=n
		tri(k,h,verts.size()-1)

# Arching, folded leaves. A separate midrib and the pairs of secondary
# veins share the same curl and bend coordinates as the leaf surface.
func blade(p:Vector3,a:float,length:float,width:float,rise:float,dye:Color,style:=0,detail:=1,roll:=.0)->void:
	var along:=axis(a)
	var across:=Vector3(-along.z,0,along.x)
	var twist:=.11*sin(2.71*a+length*4.)
	var arch:=width*.82
	if style==1:arch=width*.46
	if style==2:arch=width*.68
	if style==3:arch=length*.273
	if style==4:arch=length*.18
	var rows:int=[3,5,7][detail]
	if style==2 and detail==2:rows=13
	if style==4 and detail==2:rows=10
	var columns:=5 if detail==2 else 3
	var first:=verts.size()
	for j in range(rows+1):
		var t:=float(j)/rows
		var near_tip:=1.-t
		var bow:=arch*sin(t*PI)
		var slope:=rise+arch*PI*cos(t*PI)
		var curl:=length*twist*t*t
		var mid:=p+along*length*t+Vector3.UP*(rise*t+bow)+across*curl
		var w:=maxf(.015,sin(PI*t))
		match style:
			1:w=pow(w,.45)*(1.26-.57*t)
			2:w*=1.+.346*sin(t*PI*5.)
			3:w=pow(w,.67)*(1.48-.79*t)
			4:w=pow(w,.55)*(1.066+.289*cos(j*PI))
			_:w=pow(w,.78)
		var skew:=roll+.139*sin(a*7.+t)
		var tone:=dye.darkened(.309*near_tip).lerp(TIP,smoothstep(.124,1.,t)*.326)
		if dye.b>.81:tone=dye.lerp(Color.WHITE,.347*t).darkened(.166*near_tip)
		for i in columns:
			var u:=2.*i/(columns-1)-1.
			var ridge:=-absf(u)*.261-u*u*.112
			var v:=mid+across*w*width*u+Vector3.UP*w*width*(ridge+skew*u)
			if style==1:v+=along*absf(u)*length*.095*(t-.636)
			if style==2:v+=along*absf(u)*length*.079*sin(t*PI*5.-.7)
			if style==4:v+=along*absf(u)*length*.073*cos(j*PI)
			var n:=Vector3.UP-along*slope/length+across*(.669*u-skew)
			var shade:=tone.lightened(.033*(1.-absf(u))).darkened(absf(u)*.092)
			point(v,n,shade,BLADE,u,t)
			if i and j:quad(first+(j-1)*columns+i-1,columns)

# A rolled peony shell is swept along a radial arc. The arc turns inward
# at the lip, and one shoulder slips below the next petal in the whorl.
func cup(p:Vector3,b:Basis,r:float,hue:Color,layers:int,closed:=false)->void:
	var inner:=hue.darkened(.365)
	if hue.g>.57:inner=hue.lerp(Color("#de682c"),.56)
	if hue.b>hue.r:inner=hue.lerp(Color("#432487"),.45)
	var rim:=hue.lerp(Color("#fff7e2"),.746)
	if hue.b>hue.r:rim=hue.lerp(Color("#fff1ff"),.81)
	var rows:int=[3,4,6][quality]
	var cols:int=[4,5,9][quality]
	for layer in layers:
		var t:=float(layer)/maxi(1,layers-1)
		var n:=maxi(4,(5 if closed else [6,7,9][quality])-roundi(t*3.))
		var radius:=r*lerpf(1.,.31 if not closed else .43,t)
		var height:=r*lerpf(.341,1.,t)
		if closed:height=r*lerpf(1.48,1.72,t)
		for i in n:
			var a:=float(i)*TAU/n+layer*2.4
			var ripple:=.098*sin(a*3.274+2.01*t)
			var start:=verts.size()
			var lip:=hue.lerp(rim,.887-.239*t+.096*sin(i*3.9))
			var core:=hue.lerp(inner,.193*t+.028)
			for j in range(rows+1):
				var s:=float(j)/rows
				var w:=PI/n*(.291+1.071*pow(sin(s*2.56),.43))
				# At the bud stage the petal tip bends all the way over the heart.
				var arch:=s*(1.238+t*.864+(.858 if closed else .0))
				var radial:=.051+.976*sin(arch)
				var slope:=cos(arch)*1.76
				var rise:=pow(s,1.484-.421*t)
				for k in cols:
					var u:=float(k)*2./(cols-1)-1.
					var angle:=a+w*u+.108*s
					var d:=b*axis(angle)
					var across:=b*axis(angle+PI*.5)
					var notch:=.034*cos(u*TAU+ripple*4.8)
					var shoulder:=1.+.157*u-.279*pow(absf(u),2.55)+ripple-notch
					var h:=height*rise*shoulder
					var rad:=radius*radial*(1.-.084*u-.201*pow(absf(u),2.674)+.038*sin(PI*u)+.632*ripple)
					if closed:rad=radius*radial*(1.-.07*u-.047*u*u+.426*ripple)
					var v:=p+d*rad+b.y*h
					var normal:=b.y*(.34+slope*.54)-d*(.187+s*.734)+across*(.51*u-.14)
					if t>.75:normal+=b.y*.39
					var col:=inner.lerp(core,smoothstep(.06,.68,s))
					col=col.lerp(lip,pow(s,4.75)).darkened(absf(u)*.136)
					point(v,normal,col,PETAL,u,s)
					if j and k:quad(start+(j-1)*cols+k-1,cols)
	if closed:
		bead(p+b.y*r*.916,Vector3(.584,.674,.584)*r,hue,9,5,b,PETAL,hue.lightened(.38))
		for k in 5:
			var d:=b*axis(TAU*k/5.)
			var w:=b.y.cross(d)*r*.39
			var base:=verts.size()
			var mid:=p+d*.785*r+b.y*.166*r
			point(p-b.y*.18*r,-b.y,LEAF0,BLADE)
			point(mid-w,d-b.y*.47,LEAF1,BLADE,-1.,.5)
			point(mid+w,d-b.y*.47,LEAF1,BLADE,1.,.5)
			point(p+d*.968*r+b.y*.937*r,d, TIP,BLADE,0.,1.)
			quad(base,2)
	else:
		pollen(p+b.y*r*.799,b,r,false)

func pollen(p:Vector3,b:Basis,r:float,poppy:bool)->void:
	var rings:int=[1,1,2][quality]
	var count:int=[4,9,16][quality]
	var base_color:=Color("#36112b") if poppy else Color("#ff8b16")
	bead(p,Vector3(.294,.126,.294)*r,base_color,7,3,b,PETAL)
	for band in rings:
		for i in count:
			var a:=TAU*i/count+.297*band
			var d:=b*axis(a)
			var lateral:=b*axis(a+PI*.5)
			var center:=p+(d*(.232-.085*band)+b.y*(.114+.037*sin(i*7.9)+band*.042))*r
			var peak:=center+b.y*.096*r
			var tint:=Color("#6a2644") if poppy else CREAM
			var dark:=Color("#241029") if poppy else Color("#e66b0e")
			var first:=verts.size()
			point(center-b.y*.118*r,-b.y,dark,PETAL)
			point(peak,b.y,tint,PETAL)
			for k in 4:
				var n:=d if k==0 else (lateral if k==1 else (-d if k==2 else -lateral))
				var col:=base_color.lerp(tint,.24 if poppy else .57)
				point(center+n*r*.056,n+b.y*.22,col,PETAL)
			for k in 4:
				var v:=first+k+2
				var w:=first+(k+1)%4+2
				tri(first+1,v,w)
				tri(first,w,v)
	if poppy:
		bead(p+b.y*r*.118,Vector3(.136,.174,.136)*r,Color("#81902b"),8,4,b,PETAL,Color("#e7e684"))
		for i in 7:
			var d:=b*axis(TAU*i/7.)
			branch(p+b.y*r*.287,p+(d*.102+b.y*.257)*r,.015*r,.012*r,Color("#635431"),3,PETAL)

# Styles are violet, poppy, lily, iris, apple and marigold.
func petals(p:Vector3,b:Basis,r:float,hue:Color,style:int,number:int,start_ang:=.0)->void:
	var high:=hue.lerp(Color("#fff2df"),.586)
	var throat:=hue.darkened(.41)
	var rows:int=[4,5,13][quality]
	var cols:int=[3,5,9][quality]
	var width:float=[.398,.552,.318,.402,.438,.27][style]
	if style==1:throat=Color("#400d2c")
	if style==4:throat=Color("#df5276")
	if style==2 and hue.b>hue.r:throat=Color("#d87d46")
	for i in number:
		var angle:=start_ang+i*TAU/number
		var d:=b*axis(angle)
		var side:=b*axis(angle+PI*.5)
		var first:=verts.size()
		var wave:=sin(i*4.29+start_ang)
		var extent:=r*(1.+wave*.067)
		var span:=width*r*(1.+wave*.095)
		for j in range(rows+1):
			var t:=float(j)/rows
			var x:=t
			var y:=.21*t*t
			var slope:=.42*t
			var w:=maxf(.013,sin(PI*t))
			match style:
				0:
					w=pow(w,.59)*(.47+t*.896)
					if i==1:w*=1.091
				1:
					w=pow(w,.441)*(.59+.777*t)
					x=sin(t*1.413)
					y=.88*pow(t,1.81)
					slope=t*1.996
				2:
					w=pow(w,.639)*(.926-.347*t*t)
					x=sin(t*1.537)
					y=.39*sin(3.146*t)+.052*t
					slope=1.338*cos(3.146*t)
				3:
					w=pow(w,.53)*(.31+t*1.09)
					y=.235*sin(4.06*t)
					slope=.894*cos(4.06*t)
				4:
					w=pow(w,.624)*(.686+t*.659)
					y=.233*t*t
				5:
					w=pow(w,.57)*(.819+t*.43)
					y=.636*t*t
					slope=t*.94
			for k in cols:
				var u:=float(k)*2./(cols-1)-1.
				var crinkle:=.011*sin(u*8.46+wave)*t*t
				if style==1 or style==3:crinkle*=3.936
				var across:=w*u*span
				var dip:=.061*absf(u)*w+crinkle
				var tip:=y+t*.088*wave+dip
				if style==3:tip+=sin(t*4.7+u*5.31)*t*.07
				var offset:=x+u*t*.029-absf(u)*w*.043
				if style==1:offset+=.087*sin(u*6.28+.5)*t*t
				if style==3:offset+=.037*sin(u*9.69+t*5.49)
				if style==2:offset+=.059*(1.-absf(u))*t*t
				var v:=p+d*extent*offset+side*across+b.y*tip*r
				var n:=b.y-d*slope-side*(u*.376+crinkle*6.09)
				var c:=throat.lerp(hue,smoothstep(.04,.54,t))
				c=c.lerp(high,(.16+.54*smoothstep(.63,1.,t))*(.74+.26*wave))
				if style==1:c=c.lerp(high,.211*smoothstep(.776,1.,t))
				if style==2:c=c.lerp(high,.262*absf(u))
				if style in [0,3] and absf(u)<.1 and t<.69:
					c=c.lerp(CREAM,.63*(1.-t))
				point(v,n,c,PETAL,u,t)
				if k and j:quad(first+(j-1)*cols+k-1,cols)

func blossom(kind:int,p:Vector3,b:Basis,r:float,hue:Color,closed:=false)->void:
	hinge=p
	if kind==0:
		var layers:int=[3,3,5][quality]
		cup(p,b,r,hue,mini(2,layers) if closed else layers,closed)
	elif not closed:
		if kind==1:
			petals(p,b,r,hue,0,5,.294)
			bead(p+b.y*r*.062,Vector3(.167,.137,.157)*r,YELLOW,6,3,b,PETAL,CREAM)
			if quality>0:
				for i in 5:bead(p+b.y*r*.125+b*axis(i*1.256)*r*.119,Vector3.ONE*r*.059,CREAM,4,2,b,PETAL)
		else:
			petals(p,b,r,hue,1,6,.865)
			pollen(p+b.y*r*.058,b,r,true)
	else:
		bead(p+b.y*.96*r,Vector3(.756,1.13,.756)*r,hue,8,4,b,PETAL)
		for j in 4:
			var normal:=b*axis(j*PI*.5)
			var base:=p+(normal*.445+b.y*.886)*r
			var frame:=b*Basis(Vector3.UP,-j*PI*.5)*Basis(Vector3.BACK,-.086)
			var dye:=LEAF1 if kind==2 and j in [0,2] else hue.lightened(.102*(j%3))
			bead(base,Vector3(.346,.994,.63)*r,dye,5,3,frame,PETAL)
		if kind==1:
			bead(p+b.y*r*1.69,Vector3(.697,.523,.697)*r,hue,7,3,b,PETAL)

func foliage(kind:int,basal:bool)->void:
	var count:int=[11,14,12][kind]
	var style:int=[0,1,2][kind]
	var tint:Color=[Color("#356944"),Color("#486927"),Color("#63893e")][kind]
	for layer in (1 if basal else 2):
		for i in count-layer*3:
			var a:=2.39996*i+.27+layer*2.013+kind*.597+(1.739 if basal else 0.)
			var offset:=.04+.026*cos(i)
			var start:=axis(a)*(.09+.079*layer)+Vector3.UP*(.049 if basal else .117+.144*layer)
			var length:=.634 if basal else .881-layer*.158
			var width:float=[.209,.233,.122][kind]
			var rise:=.024+offset if basal else .161+.128*layer+.071*sin(i*1.414)
			if kind==2 and not basal:rise+=.108
			var dye:=tint.lerp(Color("#8d9f3a"),.183+.154*sin(i*2.95)+.092*layer)
			if basal:dye=dye.darkened(.286)
			blade(start,a,length+offset,width+.023*sin(i*1.7),rise,dye,style,0 if basal else quality)

func cluster(kind:int,closed:bool,with_base:bool)->void:
	if with_base:
		foliage(kind,true)
		foliage(kind,false)
	var count:int=[7,10,7][kind]
	for i in count:
		var a:=2.39996*i+kind*.174
		var spread:float=.812*sqrt((i+.28)/count)
		var r:float=[.364,.277,.367][kind]*(1.+.093*cos(i*4.23))
		var y:float=[.73,.54,.88][kind]+.082*sin(a*2.)+.252*(1.-spread)
		var hue:Color=[PINK,PLUM,RED][kind]
		var bud:=closed or i>=count-2
		if kind==0:
			# Asymmetric whorls leave space between the large flower heads.
			a=[1.11,2.77,-.44,4.11,1.47,2.07,.54][i]
			spread=[.048,.638,.687,.741,.686,.846,.829][i]
			y=[.986,.763,.736,.688,.707,.816,.879][i]
			r=[.447,.358,.348,.309,.313,.152,.147][i]
			hue=PINK.lerp(Color("#ffedce"),[.04,.276,.88,.469,.036,.13,.18][i])
		elif kind==1:
			hue=PLUM.lerp(Color("#d0a6ff"),.308*(1.+sin(i*3.13+.73)))
		else:
			bud=closed or i>=4
			y+=.149*sin(i*4.2)
			if i in [0,3,4,5]:y+=.173
			if i==0:spread=.234
		if bud:
			if kind==0:r=minf(r,.148)
			else:r*=.343
		var d:=axis(a)
		var p:=d*spread+Vector3.UP*y
		var root:=d*spread*.46+Vector3.UP*.055
		var stem:=p-root
		var bent:=root+stem*.7+d*.046
		var reach:=d*(.16+.666*spread)+Vector3.UP+Vector3.BACK*.231
		if not closed and kind==2 and i in [0,2]:
			var capsule:=p+Vector3(.182,.011,-.081)
			branch(bent,capsule,.015,.012,LEAF1)
			bead(capsule,Vector3(.053,.081,.056),TIP,7,4)
			bead(capsule+Vector3.UP*.067,Vector3(.051,.014,.051),Color("#744d21"),7,3)
		if bud and kind>0:
			var fin:=p+d*.067+Vector3.UP*.045
			p+=d*.109-Vector3.UP*.036
			branch(bent,fin,.016,.013,STALK)
			branch(fin,p,.014,.013,STALK)
			reach=d*.41-Vector3.UP
		else:
			branch(bent,p,.02,.018,STALK)
		branch(root,bent,.022,.019,LEAF1)
		for j in (2 if kind!=1 else 1):
			var direction:=a+.94+j*2.43
			var col:=LEAF1.lerp(LEAF0,.51+.394*sin(a))
			blade(root+stem*(.528+.181*j),direction,.408-.071*j,.131,.044-.022*j,col,kind,0)
		blossom(kind,p,aim(reach),r,hue,bud)

func stemmed(kind:int,closed:bool)->void:
	var hue:Color=[PINK,PLUM,RED][kind]
	var n:=3 if closed else (1 if kind==0 else 2)
	for j in n:
		var d:=axis(.19+j*2.399)
		var start:=Vector3(-.082,.0,.061)
		var head:=Vector3(.061,.692,.0)
		if closed:head=d*.317+Vector3.UP*(.513+.112*cos(j*3.4))
		elif j:head+=Vector3(.456,-.211,.107)
		var middle:=start.lerp(head,.468)-Vector3(.071,.0,.017)
		var frame:=aim(Vector3(.007,.815,.698))
		var droops:bool=kind!=0 and (closed or j>0)
		if droops:
			d=d if closed else Vector3.RIGHT
			var bend:=head+d*.048+Vector3.UP*.052
			var last:=middle
			for i in 7:
				var t:=(i+1.)/7.
				var tip:=middle.lerp(bend,t)+Vector3.UP*(.14*sin(t*PI))
				branch(last,tip,.023-.006*t,.022-.006*t,STALK)
				last=tip
			head=bend+d*.081-Vector3.UP*.073
			frame=aim(d*.336+Vector3.DOWN)
			branch(bend,head,.016,.012,STALK)
		else:
			var last:=middle
			for i in 5:
				var t:=(i+1.)/5.
				var tip:=middle.lerp(head,t)-Vector3.RIGHT*(.034*sin(t*PI))
				branch(last,tip,.024-.003*t,.024-.003*t,STALK)
				last=tip
		branch(start,middle,.026,.023,LEAF1)
		for i in (3 if closed else 5):
			var a:=2.399*i+1.116*j+.359
			var base:=start.lerp(middle,.56+.139*i)
			blade(base,a,.487-.076*j,.157,.063+.084*cos(i*2.61),LEAF1.lerp(LEAF0,.183*i),kind,quality)
		blossom(kind,head,frame,.121 if droops or closed else .435,hue,closed or droops)

func hybrid(slot:int)->void:
	var tint:Color=[Color("#ff8f1c"),Color("#ff5578"),Color("#5a249c"),Color("#ffaf0c"),Color("#ff5e43"),Color("#8391ed")][slot]
	var head:=Vector3(.0,.888,.0)
	var n:=aim(Vector3(.013,.879,.621))
	for i in 24:
		var a:=i*2.39996
		var p:=axis(a)*(.043+.06*(i%3))+Vector3.UP*.027
		var height:=.131+.115*(i%3)+.09*sin(3.*a)
		var hue:=LEAF0.lerp(LEAF1,.166*(i%6))
		if slot==5:hue=hue.lerp(Color("#225689"),.396)
		blade(p,a,.913-.114*(i%3),.176,height,hue,2 if slot==4 else 0,quality)
	branch(Vector3.ZERO,head,.064,.043,LEAF0)
	hinge=head
	match slot:
		0,5:
			petals(head,n,.827,tint,2,7)
			cup(head+n.y*.093,n,.557,tint,4)
			for j in 6:
				var p:=head+n*axis(TAU*j/6.)*.096+n.y*.516
				bead(p,Vector3.ONE*.037,CREAM,5,3)
		1:
			cup(head,n,.704,tint,6)
		2:
			petals(head,n,.859,tint,3,3,1.54)
			for i in 3:
				var a:float=TAU*i/3.+.491
				var frame:=n*Basis(Vector3.UP,-a)*Basis(Vector3.BACK,.737)
				petals(head,frame,.701,tint.lightened(.079),3,1)
			pollen(head+n.y*.218,n,.376,false)
		3:
			petals(head,n,.822,tint,2,6)
			petals(head+n.y*.104,n,.419,Color("#fa6b14"),5,9,.56)
			pollen(head+n.y*.188,n,.51,false)
			for i in 5:
				var dir:=n*axis(TAU*i/5.)
				var end:=head+n.y*.772+dir*.269
				branch(head,end,.012,.008,Color("#ed9412"))
				bead(end,Vector3(.034,.051,.041),Color("#ffd43a"))
		4:
			blossom(2,head,n,.695,tint)
	for i in 3:
		var a:float=[.171,2.71,4.68][i]
		var pos:=axis(a)*.783+Vector3.UP*(.686+.181*cos(i*3.77))
		var frame:=aim(axis(a)*.163+Vector3.UP+Vector3.BACK*.226)
		branch(axis(a)*.189,pos,.021,.013,LEAF1)
		if slot in [2,3] and i<2:blossom(1,pos,frame,.217,tint)
		else:blossom(2 if slot==4 else 0,pos,frame,.117,tint,true)
	# Small quartz clusters sit on the same soil line as the leaves.
	for j in 7:
		var a:=j*.321+1.108
		var p:=axis(a)*(.811+.066*sin(a*7.))+Vector3.UP*.003
		var end:=p+axis(a)*.044+Vector3.UP*(.07+.032*(j%3))
		branch(p,end,.062,.007,tint.lightened(.4),5,WAX)
		bead(p+axis(a+1.51)*.066,Vector3(.049,.041,.045),Color("#8b6552"),5,3)
