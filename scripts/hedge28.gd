extends "res://scripts/orchard28.gd"
## Short clipped myrtle, with a second layer of individual leaves. A whole
## row, its stone planter, blossoms and optional shelf step share one surface.
const Mason=preload("res://scripts/procedural_meshes.gd")
var plinth:=Mason.new()
const BASE:=Color("#487438")
const CAP:=Color("#ebba78")
const FOOT:=Color("#8b5135")

func section(x:float,z:float,pitch:float,i:int,tint:Color)->void:
	var stone:=Vector3(x,.198,z+pitch*.156)
	plinth.slab(stone,.381,pitch-.024,.155,.049,CAP.darkened(.19),FOOT)
	plinth.slab(stone+Vector3.UP*.021,.421,pitch-.016,.063,.05,CAP,Color("#c2854d"))
	var offset:=i*1.918
	# A dark central mass is visible only in the shadow of the outer leaves.
	for j in 4:
		var y:=.31+.013*sin(j*2.98+offset)
		var pos:=Vector3(x+.016*sin(i+j),y,z+pitch*(.254*j-.228))
		var green:=BASE.lerp(Color("#186144"),.35+.24*sin(j+offset))
		bead(pos,Vector3(.191,.126,.253),green,6,3,Basis.IDENTITY,BLADE,green.lightened(.139))
		for k in 6:
			var a:=k*2.4+offset+j*.73
			var start:=pos+axis(a)*.045+Vector3.UP*.063
			var length:=.211+.037*sin(i+k+j)
			var hue:=green.lerp(Color("#91b537"),.089+.048*k+.156*sin(offset+j+k))
			blade(start,a,length,.078,.026+.061*cos(a*3.1),hue,0,0,.264*sin(j+k+offset))
	# Floral accents match the adjacent vendor, broken up with cream buds.
	for j in 4:
		var phase:=j*2.43+offset
		var point:=Vector3(x+.064*cos(phase),.479+.011*sin(phase),z+pitch*(.241*j-.194)+.039*sin(phase))
		var direction:=Vector3(.736*cos(phase),1.,.28+.491*sin(phase))
		var dye:=tint.lerp(PINK,.124).lightened(.061*j)
		if (i+j)%3==0:
			bead(point,Vector3(.043,.061,.041),dye,5,3,aim(direction),PETAL,dye.lightened(.53))
		else:
			if j==1:dye=PALE
			spray(point,direction,.102+.019*sin(i+j),dye)

func row(step:Vector3,shelves:bool)->Mesh:
	if shelves:
		plinth.slab(step,1.10,.82,.05,.15,Color("#d9caae"),Color("#a39476"))
	var base:=verts.size()
	verts.append_array(plinth.verts)
	normals.append_array(plinth.normals)
	for col in plinth.colors:
		ink.append(Color(col,WOOD))
		uv.append(Vector2.ZERO)
		anchors.append(Vector2.ZERO)
	for id in plinth.indices:ids.append(base+id)
	return bake()
