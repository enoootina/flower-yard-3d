extends RefCounted
## Low-cost glazed roof assembly for whole streets. Columns run along the
## ridge and a row follows the slope. Each curved tile uses 15 vertices,
## including its lip. The same geometry turns through 90° for front gables.
const CAP:=Color("#ce7942")
const BEAM:=Color("#935332")
const EDGE:=Color("#ebad5e")
const LINEN:=Color("#ffebc5")
const SLATE:=Color("#1c5e65")
const ALLOY:=Color("#a96a41")
const ARTS=preload("res://scripts/nursery26.gd")

static func course(a,org:Vector3,b:Basis,slope:float,w:float,tone:Color,rows:int,columns:int,scale:float,curve:float)->void:
	var width:=w/columns
	var length:=slope/rows
	var roll:=minf(width*.14,length*.158)
	var up:=Vector3.UP
	var normals:PackedVector3Array=[]
	for i in 3:
		for j in 5:
			var u:float=[-.15,-.04,1.56][i]
			var v:float=[-.72,-.12,.166,-.07,.845][j]
			normals.append((b*Vector3(u,1.,v)).normalized())
	for k in columns:
		for row in rows:
			var start:int=a.verts.size()
			var shade:Color=tone.lightened(.025*((k*13+row*7)%4))
			for i in 3:
				var u:float=[.0,.994,1.027][i]
				var lip:float=[.0,.742,-.68][i]
				for j in 5:
					var f:float=[.0,.157,.411,.791,1.][j]
					var convex:float=[-.22,.301,.145,.506,-.21][j]
					var offset:float=(k+f)*width-.5*w
					var p:=org+b*Vector3((row+u)*length+.013*scale,(convex+lip)*roll+.096*scale,offset)
					if curve>0.:p+=up*curve*pow(absf(2.*offset/w),3.)
					var col:=shade
					if i==0:col=shade.darkened(.21)
					elif i==2:col=shade.darkened(.285)
					if j==4 or j==0:col=col.darkened(.112)
					a.verts.append(p)
					a.normals.append(normals[i*5+j])
					a.colors.append(col)
					if i and j:
						var v:=start+i*5+j
						a.indices.append_array(PackedInt32Array([v-6,v-1,v,v-6,v,v-5]))

static func roof(a,base:Vector3,w:float,d:float,h:float,accent:Color,front:=false,curve:=0.)->void:
	var turn:=Basis(Vector3.UP,PI*.5) if front else Basis.IDENTITY
	var crest:=base+Vector3.UP*h
	var span:=Vector2(h,d*.5).length()
	var angle:=atan2(h,d*.5)
	var scale:=clampf(minf(w,d)*.38,.49,1.16)
	var rows:=clampi(roundi(span/.57),2,4)
	var cols:=clampi(roundi(w/.511),4,14)
	var tone:=accent.darkened(.116).lerp(SLATE,.144)
	for side in [-1,1]:
		var rot:=turn*Basis(Vector3.RIGHT,angle*side)
		var frame:=Basis(rot.z*side,rot.y,-rot.x*side)
		var middle:=crest+frame.x*span*.5
		course(a,crest,frame,span,w,tone,rows,cols,scale,curve)
		# Climb gradually at the ends to preserve the tea garden's upswept roof.
		var pieces:=8 if curve>0. else 1
		for i in pieces:
			var t:=float(i)*2./pieces-1.
			var dy:=curve*pow(absf(t),3.)
			var dy2:=curve*pow(absf(t+2./pieces),3.)
			var tilt:=atan2(dy2-dy,w/pieces)
			var pose:=(rot*Basis(Vector3.BACK,tilt)).get_euler()
			var shift:=rot.x*(w*((i+.5)/pieces-.5))+Vector3.UP*((dy+dy2)*.5)
			var centre:=middle+shift
			var width:=w/(pieces*cos(tilt))
			a.shape("box",centre,Vector3(width+.016,.118*scale,span+.066*scale),tone.darkened(.31),pose)
			var lip:=crest+frame.x*span+shift
			a.shape("box",lip-Vector3.UP*.096*scale,Vector3(width+.012,.152*scale,.151*scale),BEAM,pose)
			a.shape("box",lip-Vector3.UP*.047*scale,Vector3(width+.013,.052*scale,.168*scale),EDGE,pose)
			if side==1:
				var at:=crest+shift+Vector3.UP*.119*scale
				var axis:Vector3=(rot*Basis(Vector3.BACK,tilt)).x
				a.rod(at-axis*(width*.5+.016),at+axis*(width*.5+.016),.172*scale,CAP)
		for s in [-1,1]:
			var p:Vector3=middle+rot.x*(w*.5-.045*scale)*s+Vector3.UP*curve
			a.shape("box",p-frame.y*.09*scale,Vector3(.126*scale,.152*scale,span+.043),BEAM,rot.get_euler())
	for side in [-1,1]:
		a.shape("round",crest+turn.x*(w*.5+.018)*side+Vector3.UP*(.121*scale+curve),Vector3.ONE*.181*scale,EDGE)

static func seal(a,point:Vector3,r:float,hue:Color)->void:
	for i in 3:
		var col:Color=[BEAM,EDGE,hue.darkened(.56)][i]
		var diam:=r*(2.18-i*.232)
		a.shape("post",point+Vector3.BACK*i*.074*r,Vector3(diam,.213*r,diam),col,Vector3(PI*.5,0,0))
	for i in 5:
		var theta:=i*TAU/5.+PI*.5
		var petal:=point+Vector3(.477*cos(theta),.477*sin(theta),.249)*r
		a.shape("petal",petal,Vector3(.745,.511,.256)*r,LINEN,Vector3(0,0,theta))
	a.shape("petal",point+Vector3.BACK*.328*r,Vector3(.557,.557,.269)*r,EDGE)

static func sconce(a,p:Vector3,s:=1.)->void:
	a.shape("box",p+Vector3(0,.18,-.087)*s,Vector3(.071,.064,.276)*s,ALLOY)
	a.shape("post",p,Vector3(.212,.294,.212)*s,Color("#ffd884"))
	for sign_y in [-1,1]:
		a.shape("post",p+Vector3.UP*.148*sign_y*s,Vector3(.255,.062,.255)*s,BEAM)
		a.shape("post",p+Vector3.UP*.197*sign_y*s,Vector3(.139,.063,.139)*s,EDGE)
	for j in [-1,1]:
		a.shape("box",p+Vector3(j*.076,0,.076)*s,Vector3(.022,.272,.022)*s,BEAM)

static func plinth(a,p:Vector3,width:float,n:int,height:float)->void:
	var step:=width/n
	for j in n:
		var dye:=Color("#ce9671").lightened(.068*((j*7)%3))
		a.shape("box",p+Vector3.RIGHT*(step*(j+.5-.5*n)),Vector3(step-.016,height,.121),dye)
	a.shape("box",p+Vector3.UP*(height*.58),Vector3(width+.031,height*.206,.174),LINEN)

static func valance(a,p:Vector3,w:float,d:float,tint:Color,count:int)->void:
	ARTS.canvas(a,p,w,d,tint,LINEN,count,minf(.188,w*.044))
