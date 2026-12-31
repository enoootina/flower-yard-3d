extends Node3D
## Single local planting around the loading dock. Nothing here enters the
## navigation graph or inventory. Each material family shares one surface.
const Builder=preload("res://scripts/atelier.gd")
const Flora=preload("res://scripts/flora26.gd")
const Library=preload("res://scripts/model_library.gd")
const Wildlife=preload("res://scripts/wildlife.gd")
const Folio=preload("res://scripts/folio.gd")
const GLOW=Vector3(-2.365,1.57,-1.91)
const PALE=Color("#fff6e2")
const PEACH=Color("#ffb9a2")
const GREEN=Color("#528633")
const BARK=Color("#733c2c")
const DARK=Color("#274d32")
static var rigid:Mesh
static var orchard:Mesh
static var winter:Mesh
var bare:MeshInstance3D
var garden_border:MeshInstance3D
static var turf:Mesh
var twigs:MeshInstance3D
var meadow:MeshInstance3D
var lamp:MeshInstance3D
var halos:MeshInstance3D
var light:OmniLight3D
var front:OmniLight3D
var glass:OmniLight3D
var shelf:OmniLight3D

static func spray(f,p:Vector3,r:float,hue:Color,turn:float)->void:
	var frame:=Basis(Vector3.RIGHT,1.01)*Basis(Vector3.UP,turn)
	for j in 6:
		var rot:=frame*Basis(Vector3.UP,TAU*j/6.)
		var point:=p+rot.x*.51*r
		f.shape("petal",point,Vector3(.99,.31,.64)*r,hue.lightened(.09*(j%3)),rot.get_euler())
	f.shape("round",p+frame.y*.153*r,Vector3(.43,.34,.43)*r,Color("#ffbd46"),frame.get_euler())

static func planter(a,f,p:Vector3,s:float,col:Color)->void:
	var clay:=Color("#ae5637")
	var profile:=[0.,0.,.162,0.,.176,.037,.199,.074,.242,.207,.232,.287,.188,.345,.189,.37,.242,.37,.247,.412,.230,.435,.194,.431,.191,.39,0.,.384]
	for j in profile.size():profile[j]*=s
	a.turned(p,profile,clay,Vector3.ZERO,28)
	a.disk(p+Vector3.UP*.365*s,.215*s,.022*s,Color("#e79a54"),Vector3.ZERO,28)
	a.disk(p+Vector3.UP*.403*s,.191*s,.028*s,Color("#39261c"))
	for j in 14:
		var theta:=2.39996323*j
		var b:=p+Vector3.UP*.422*s
		Flora.garden_leaf(f,b,theta,(.27+.11*sin(theta)) * s,.094*s,(.12+.099*cos(3.*theta))*s,GREEN.darkened(.06*(j%4)))
		var dir:=Vector3(cos(theta),0,sin(theta))
		var end:=b+dir*.19*s*sqrt(j/18.)+Vector3.UP*(.368-.009*j)*s
		a.bar(b,end,.013*s,DARK)
		spray(f,end,.099*s,col.lerp(PALE,.145*(j%4)),theta)

static func build()->void:
	if rigid:return
	var a:=Builder.new()
	var f:=Builder.new()
	var grass:=Builder.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=895402
	planter(a,f,Vector3(-1.029,0,.057),.693,PEACH)
	# In snow the bare boughs take the place of the sculpted apple crown.
	# Keep them out of the summer canopy and off the fence batch.
	var bark:=Builder.new()
	var root:=Vector3(-3.08,0,-1.55)
	var elbow:=root+Vector3(.22,1.56,-.11)
	var fork:=elbow+Vector3(-.192,1.01,.26)
	bark.bar(root,elbow,.363,BARK)
	bark.bar(elbow-Vector3.UP*.11,fork,.289,BARK)
	for n in 4:
		var b:=fork+Vector3(.62*n-.65,1.11+.28*sin(n*3.1),-.492+.42*cos(n*4.2))
		var knee:=fork.lerp(b,.55)+Vector3(-.09,-.06,.124)
		bark.bar(fork,knee,.17,BARK)
		bark.bar(knee,b,.087,BARK)
		for j in 8:
			var p:=b+Vector3(rng.randf_range(-.47,.5),rng.randf_range(-.385,.37),rng.randf_range(-.54,.56))
			bark.bar(b,p,.032,BARK)
			bark.bar(p,p+Vector3(.113*cos(j),.105,.075*sin(j)),.016,BARK)
	winter=bark.finish()
	# Staggered backyard pickets, posts and rails. A single shallow curve
	# follows the existing paving on the far side of the barn.
	for i in 25:
		var x:=(i-14)*.295
		var p:=Vector3(x,.0,-5.86+.024*x*x)
		var h:=.801+.055*sin(i*1.96)
		var tone:=Color("#c79d74").lightened(.133*(i%3))
		a.soft(p+Vector3.UP*h*.5,Vector3(.173,h,.121),tone,.026)
		a.turned(p+Vector3.UP*h,[.124,0.,.035,.119,0.,.119],tone,Vector3(0,PI*.25,0),4)
		if i<24:
			for y in [.21,.611]:
				a.shape("box",p+Vector3(.143,y,-.089),Vector3(.341,.085,.081),Color("#af794f"),Vector3(0,-.068*x,0))
		for k in 4:
			var pos:=p+Vector3(.12*k,.041+.016*sin(k+i),-.38-.19*(k%2))
			Flora.leaf(f,pos,1.56+i*2.14+k*.71,.585,.19,.33,GREEN.darkened(.14*(k%3)))
			if k==1:spray(f,pos+Vector3.UP*.226,.114,Color("#eb9bc0"),.4*i)
	# Tufts lie outside the stone walkway. Draw them as a single indexed
	# mesh with a few bright tips and paler flowers in the shade.
	for i in 528:
		var x:=rng.randf_range(-2.95,2.94)
		var z:=rng.randf_range(-.65,5.62)
		if absf(x+.36*z)<.921 or (z<0. and x> -1.7):continue
		var p:=Vector3(x,.013,z)
		var h:=rng.randf_range(.037,.116)
		for j in 6:
			Flora.blade(grass,p+Vector3(.031*sin(j*3.1),0,.036*cos(j*2.7)),i*.42+2.39996*j,h*(.78+.115*j),h*.106)
		if i%10==0:
			Flora.daisy(grass,p+Vector3.UP*h*.82,.052+.021*(i%3),PALE if i%4==0 else PEACH)
	rigid=a.finish()
	orchard=f.finish()
	turf=grass.finish()

func source(at:Vector3,r:float,tone:Color)->OmniLight3D:
	var l:=OmniLight3D.new()
	l.light_color=tone
	l.omni_range=r
	l.omni_attenuation=1.29
	l.shadow_enabled=false
	l.position=at
	add_child(l)
	l.hide()
	return l

func setup(g)->void:
	name="AppleBlossom"
	g.add_child(self)
	position=g.market.DOCK
	if g.market.campaign.region!=0:
		hide()
		return
	build()
	Builder.instance(self,rigid)
	bare=Builder.instance(self,winter)
	garden_border=Builder.instance(self,orchard)
	Library.wind(garden_border)
	twigs=Folio.place(self,9,1,3.98,Vector3(-3.11,.03,-1.69),.51)
	twigs.scale.y=1.08
	Folio.place(self,9,8,2.025,Vector3(-3.031,0,-1.35),.316)
	Folio.place(self,9,8,2.046,Vector3(2.567,.021,-2.678),-.582)
	Folio.place(self,9,5,1.267,Vector3(3.045,.027,-1.729),.08)
	Folio.place(self,9,6,.86,Vector3(2.688,.03,-1.138),.44)
	Folio.place(self,9,0,3.319,Vector3(.284,.0,-5.896),.05)
	meadow=Builder.instance(self,turf)
	Library.wind(meadow)
	meadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var at:=GLOW-Vector3.UP*1.57
	var pole:=Folio.place(self,9,4,.923,at-Vector3(.285,0,0),.1)
	pole.scale.y=1.57/(1.724*.923/1.113)
	lamp=Builder.instance(self,Wildlife.model("lantern"),at)
	halos=Builder.instance(self,g.climate.lighting26.halo_mesh,GLOW)
	halos.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light=source(GLOW,4.2,Color("#ffac58"))
	front=source(Vector3(-2.31,2.77,3.83),5.56,Color("#ffcf99"))
	shelf=source(Vector3(-.14,1.23,-.27),2.13,Color("#ffbd71"))
	glass=source(Vector3(1.784,1.13,-1.168),2.10,Color("#ffd781"))
	refresh(g,g.graphics_level(),g.climate.daylight)

func refresh(g,q:int,dusk:float)->void:
	if not is_inside_tree() or not twigs:return
	var near:bool=g.focus.distance_squared_to(position)<132. and not g.estate.inside
	var close_walk:bool=g.market.campaign.porch_light and g.graphics_level()>0
	var green:bool=g.market.campaign.region==0 and g.climate.index()!=3
	visible=g.market.campaign.region==0
	twigs.visible=green
	bare.visible=not green
	garden_border.visible=green and near and q>=1
	meadow.visible=green and near and (q>=1 or close_walk)
	lamp.visible=dusk>.08
	halos.visible=lamp.visible and (q>0 or close_walk)
	light.visible=near and lamp.visible and q>0
	light.light_energy=1.32*dusk
	front.visible=near and (q>=2 or close_walk) and dusk>.05
	front.light_energy=1.67*dusk
	shelf.visible=near and q>0 and dusk>.05
	shelf.light_energy=.581*dusk
	glass.visible=near and q>=2 and dusk>.05
	glass.light_energy=.97*dusk
