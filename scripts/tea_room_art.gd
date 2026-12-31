extends "res://scripts/hanami_art.gd"
## Pieces for an open-front tea house. Each rigid part shares a baked mesh.
const CHESTNUT:=Color("#763d2b")
const CEDAR:=Color("#ae5637")
const SILK:=Color("#ffebb0")
const LAGOON:=Color("#266566")
const GLASS:=Color("#aad9db")
const ROSEWOOD:=Color("#af405a")
const CARMINE:=Color("#ee697a")
const AMBER:=Color("#ffd35d")
const ASH:=Color("#414252")
const WALLS:=[Color("#f8dea0"),Color("#ffe0d9"),Color("#bddecd"),Color("#f7d8af")]
const LACQUERS:=[Color("#813f2e"),Color("#7e3e52"),Color("#265b5b"),Color("#5e514e")]
const COATS:=[Color("#ed9758"),Color("#905236")]
static var room_pieces:={}
static func part(key:String,n:=0)->Mesh:
	var code:=key+str(n)
	if not room_pieces.has(code):
		var a=load("res://scripts/tea_room_art.gd").new()
		match key:
			"pool":a.courtyard()
			"interior":a.panels(n)
			"floor":a.tiling(n)
			"shelf":a.showcase()
			"award":a.award(n)
			"piece":a.furnishing(n)
			"pet":a.companion(n)
			"leg":a.limb(n)
			"tail":a.tail_mesh(n)
			"heart":a.heart()
		room_pieces[code]=a.finish()
	return room_pieces[code]

func courtyard()->void:
	# Reflecting pool below the raised timber platform.
	slab(Vector3(0,-.92,0),62,62,.14,.12,LAGOON,LAGOON)
	for i in 58:
		var theta:=i*2.39
		var distance:=6.35+fposmod(i*1.72,7.3)
		var center:=Vector3(cos(theta)*distance,-.92,sin(theta)*distance)
		puff(center,.85,.025,1.66,Color("#317b77"),Vector3(0,theta+.2,0))
		puff(center+Vector3(.32,.021,.14),.36,.017,.52,Color("#73a951"),Vector3(0,theta+.5,0))
		if i%4==0:rosette(i%3,center+Vector3(.34,.08,.19),.54,true)
	for j in 35:
		var theta:=j*TAU/35.
		var anchor:=Vector3(cos(theta)*5.97,-.72,sin(theta)*5.95)
		if anchor.z>3.1 and absf(anchor.x)<1.9:continue
		puff(anchor,1.07,.77,1.23,Color("#487581").lightened(.045*(j%3)),Vector3(.03,theta,.27))
		puff(anchor+Vector3.UP*.23,1.16,.52,.9,Color("#7eac65"),Vector3(.18,theta,0))
		if j%2==0:
			for k in 5:
				puff(anchor+Vector3(.32*cos(k*2.38),.36+(.27 if k==0 else .04),.27*sin(k*2.38)),.64,.52,.57,Color("#477c52").lightened(.06*k))
			for k in 4:
				var pos:=anchor+Vector3(.33*cos(k*1.57),.65,.31*sin(k*1.57))
				puff(pos,.25,.19,.28,CARMINE if j%3==0 else SILK)
	soft(Vector3(0,-.46,0),7.94,.83,7.68,.22,CHESTNUT)
	soft(Vector3(0,-.21,0),8.06,.12,7.78,.09,BRASS)
	soft(Vector3(0,-.12,0),8.03,.15,7.77,.12,CEDAR)
	for i in 4:
		var p:=Vector3(0,-.17-i*.185,4.+i*.32)
		soft(p,2.4+i*.12,.21,.36,.065,CEDAR.lightened(.07*i))
		soft(p+Vector3.UP*.106,2.39+i*.12,.035,.37,.025,WOOD)
	for side in [-1,1]:
		for i in 6:
			soft(Vector3(side*(1.34+.455*i),.24,3.69),.10,.51,.1,.02,CEDAR)
		soft(Vector3(side*2.48,.5,3.69),2.52,.11,.14,.035,LACQUER)
		soft(Vector3(side*2.48,.22,3.69),2.52,.09,.11,.03,LACQUER)
		lampion(Vector3(side*1.43,.57,3.69),.8)
		for j in 5:
			var p:=Vector3(side*(4.25+.49*sin(j*2.34)),-.6,-4.21+j*.28)
			var h:=2.12+.79*cos(j*1.53)
			rod(p,p+Vector3.UP*h,.095,TEA)
			for k in 3:
				var a:=p+Vector3.UP*(h*(k+1)/3.)
				shape("post",a,Vector3(.125,.052,.125),PINE)
				leaf(a,k*1.94,.56,.11,.2,TEA)
				leaf(a,k*1.94+2.9,.37,.09,.28,LEAF)

func tiling(n:int)->void:
	var dye:Color=[Color("#e2af69"),Color("#caba7c"),Color("#955737"),Color("#bfdbd0")][n]
	slab(Vector3(0,-.045,0),7.62,7.34,.066,.05,LACQUERS[n],CHESTNUT)
	for side in [-1,1]:
		soft(Vector3(side*3.86,-.04,0),.24,.088,7.6,.04,WOOD)
		soft(Vector3(0,-.04,side*3.73),7.62,.088,.19,.033,WOOD)
	if n==1:
		for i in 3:
			for j in 4:
				var p:=Vector3((i-1)*2.534,-.013,(j-1.5)*1.823)
				slab(p,2.523,1.802,.035,.031,dye.lightened(.035*((i+j)%3)),CHESTNUT)
				for k in 12:
					shape("box",p+Vector3(0,.004,(k-5.5)*.136),Vector3(2.28,.006,.02),dye.lightened(.17))
				for side in [-1,1]:
					shape("box",p+Vector3(side*1.2,.01,0),Vector3(.095,.012,1.8),LAGOON)
	elif n==3:
		for i in 9:
			for j in 9:
				var p:=Vector3((i-4)*.845,-.011,(j-4)*.81)
				slab(p,.825,.79,.055,.064,dye.lightened(.33*((i+j)%2)),PALE)
				if (i+j)%3==0:
					soft(p+Vector3.UP*.003,.20,.009,.2,.04,LAGOON,Vector3(0,.785,0))
	else:
		for i in 19:
			for j in 5:
				var w:=1.52
				var x:=(j-2.)*w
				if i%2==1:
					if j in [0,4]:
						w=.77
						x=signf(j-2.)*3.413
					else:x=(j-2.)*2.
				if i%2==1 and j>0 and j<4:w=1.99
				slab(Vector3(x,-.008,(i-9)*.384),w-.009,.372,.042,.024,dye.lightened(.04*(1.+cos(i*6.79+j*3.21))),CHESTNUT)
	# Copper floor medallion. The central crossing is always kept clear.
	shape("post",Vector3.UP*.002,Vector3(1.43,.014,1.43),BRASS)
	shape("post",Vector3.UP*.013,Vector3(1.31,.014,1.31),[ROSEWOOD,LAGOON,ROSEWOOD,LAGOON][n])
	for i in 5:
		var a:=i*1.257
		puff(Vector3(cos(a)*.307,.023,sin(a)*.307),.47,.012,.27,SILK,Vector3(0,-a,0))
	shape("post",Vector3.UP*.033,Vector3(.28,.023,.28),AMBER)

func lampion(p:Vector3,s:float)->void:
	orb(p+Vector3.UP*.31*s,.41*s,.55*s,.41*s,Color("#ff9962"))
	for i in 5:
		var r:float=[.3,.403,.433,.403,.30][i]*s
		shape("post",p+Vector3.UP*(.12+i*.096)*s,Vector3(r,.038*s,r),AMBER)
	for height in [.05,.575]:
		shape("post",p+Vector3.UP*height*s,Vector3(.26*s,.094*s,.26*s),CHESTNUT)

func panels(n:int)->void:
	var base:Color=WALLS[n]
	var wood:Color=LACQUERS[n]
	soft(Vector3(0,1.42,-3.65),7.91,2.87,.21,.07,base)
	for side in [-1,1]:
		# Side walls end in a waist-high railing, leaving foreground furniture visible.
		soft(Vector3(side*3.81,1.14,-2.36),.17,2.3,2.72,.05,base)
		soft(Vector3(side*3.81,2.34,-2.36),.24,.16,2.94,.06,wood)
		soft(Vector3(side*3.81,1.16,-1.03),.2,2.4,.22,.04,wood)
		for k in 5:soft(Vector3(side*3.82,.32,-.61+k*.97),.13,.72,.15,.035,wood)
		for y in [.12,.64]:soft(Vector3(side*3.81,y,1.3),.15,.095,4.78,.03,wood)
		for i in 6:
			soft(Vector3(side*3.69,1.13,-3.43+i*.428),.10,2.25,.04,.019,wood)
		for i in 4:soft(Vector3(side*3.685,.47+i*.55,-2.37),.11,.041,2.36,.02,wood)
		for x in [1.35,3.72]:
			soft(Vector3(side*x,1.48,-3.49),.17,3.0,.22,.044,wood)
			soft(Vector3(side*x,2.67,-3.49),.23,.085,.29,.035,BRASS)
		var frame:=Vector3(side*2.54,1.57,-3.48)
		soft(frame,1.96,1.62,.12,.038,wood)
		soft(frame+Vector3.BACK*.06,1.72,1.4,.08,.03,GLASS)
		# Layered hills, a sunset and a silhouette painted onto the shoji.
		puff(frame+Vector3(.38*side,.36,.124),.38,.38,.032,AMBER)
		for j in 5:
			orb(frame+Vector3((j-2)*.31,-.42+.13*sin(j+side),.133+j*.004),.67,.67,.033,LAGOON.lightened(.085*j))
		for j in 5:
			soft(frame+Vector3((j-2)*.42,0,.165),.04,1.5,.04,.01,wood)
		for j in 4:
			soft(frame+Vector3(0,(j-1.5)*.465,.17),1.85,.044,.05,.01,wood)
		soft(frame+Vector3(0,-.83,.14),2.10,.12,.43,.045,WOOD)
		rod(Vector3(side*3.47,2.8,-3.03),Vector3(side*3.47,2.44,-3.03),.046,BRASS)
		lampion(Vector3(side*3.47,1.75,-3.03),1.13)
	for y in [.13,.59,2.76]:
		soft(Vector3(0,y,-3.49),7.8,.12,.18,.04,wood)
	soft(Vector3(0,2.94,-3.53),8.09,.22,.5,.065,wood)
	soft(Vector3(0,3.06,-3.52),8.24,.065,.51,.03,BRASS)
	for s in [-1,1]:
		Teahouse26.seal(self,Vector3(s*1.363,2.947,-3.24),.146,LAGOON)
		for j in 4:
			var p:=Vector3(s*(1.654+.614*j),2.82,-3.329)
			rod(p+Vector3(0,.092,.063),p+Vector3(0,-.174,-.135),.079,CEDAR)
	# Four motifs repeat at the top and beside the windows.
	for x in range(-4,5):
		for h in 2:
			var pos:=Vector3(.287*x,.98+1.54*h,-3.532)
			match n:
				0:soft(pos,.108,.108,.042,.016,Color("#eaad6a"),Vector3(0,0,.78))
				1:flower_mark(pos,.108,CARMINE)
				2:
					for k in 5:
						var a:=k*PI/4.
						puff(pos+Vector3(.116*cos(a),.105*sin(a),0),.069,.055,.045,LAGOON)
				3:
					rod(pos-Vector3.UP*.072,pos+Vector3.UP*.09,.028,PINE)
					puff(pos+Vector3(.06,.03,0),.128,.065,.06,TEA,Vector3(0,0,.63))
	for side in [-1,1]:
		for j in 5:
			var x:=float(side)*(1.72+j*.391)
			if n==1:flower_mark(Vector3(x,.34,-3.514),.14,CARMINE)
			else:soft(Vector3(x,.34,-3.514),.16,.16,.04,.03,wood,Vector3(0,0,.78))

func showcase()->void:
	soft(Vector3(0,.61,-3.149),2.43,1.2,.56,.10,CHESTNUT)
	soft(Vector3(0,.63,-2.88),2.28,.79,.071,.02,CEDAR)
	for j in 3:
		soft(Vector3((j-1)*.73,.65,-2.824),.69,.75,.071,.023,WOOD)
		orb(Vector3((j-1)*.73,.76,-2.759),.11,.11,.09,BRASS)
		shape("post",Vector3((j-1)*.73,1.334,-3.13),Vector3(.57,.062,.57),ROSEWOOD)
	soft(Vector3(0,1.232,-3.16),2.55,.14,.8,.046,WOOD)
	soft(Vector3(0,1.29,-3.16),2.56,.03,.81,.018,BRASS)

func award(n:int)->void:
	var dye:Color=[CARMINE,AMBER,GLASS,Color("#ffdf66"),PLUM][n]
	shape("post",Vector3.UP*.045,Vector3(.38,.09,.38),LAGOON)
	shape("post",Vector3.UP*.14,Vector3(.26,.11,.26),BRASS)
	rod(Vector3.UP*.107,Vector3.UP*.42,.084,GOLD)
	if n==3:
		rosette(0,Vector3.UP*.54,.73)
		for j in 6:
			var a:=j*TAU/6.
			puff(Vector3(cos(a)*.206,.53+sin(a)*.204,-.035),.24,.2,.14,BRASS)
	else:
		for side in [-1,1]:
			for i in 6:
				var a:=i*PI/5.
				var b:=(i+1)*PI/5.
				rod(Vector3(side*(.15+.14*sin(a)),.52+.136*cos(a),0),Vector3(side*(.15+.14*sin(b)),.52+.136*cos(b),0),.041,BRASS)
		orb(Vector3.UP*.436,.392,.35,.392,dye)
		shape("post",Vector3.UP*.55,Vector3(.407,.16,.407),dye)
		shape("post",Vector3.UP*.63,Vector3(.445,.055,.445),BRASS)
		orb(Vector3.UP*.664,.39,.172,.39,dye)
		orb(Vector3.UP*.776,.108,.115,.108,BRASS)

func furnishing(n:int)->void:
	match n:
		0: # Tea service on an oval lacquer table
			soft(Vector3.UP*.43,1.56,.14,1.01,.22,CHESTNUT)
			soft(Vector3.UP*.508,1.55,.032,.99,.21,BRASS)
			soft(Vector3.UP*.53,1.49,.035,.94,.2,LACQUER)
			for side in [-1,1]:
				for back in [-1,1]:rod(Vector3(side*.53,.04,back*.31),Vector3(side*.53,.41,back*.31),.125,CHESTNUT)
				var cup:=Vector3(side*.46,.566,.14)
				shape("post",cup,Vector3(.32,.048,.32),INDIGO)
				shape("post",cup+Vector3.UP*.092,Vector3(.199,.14,.199),PALE)
				shape("post",cup+Vector3.UP*.166,Vector3(.154,.015,.154),CHESTNUT)
			var pot:=Vector3(0,.74,-.08)
			orb(pot,.49,.43,.48,MARINE)
			orb(pot+Vector3.UP*.176,.32,.11,.32,PALE)
			orb(pot+Vector3.UP*.256,.085,.085,.085,BRASS)
			rod(pot+Vector3(.14,0,0),pot+Vector3(.35,.17,0),.128,MARINE)
			for i in 6:
				var a:=i*PI/6.
				var b:=(i+1)*PI/6.
				rod(pot+Vector3(-.14-.21*sin(a),.145*cos(a),0),pot+Vector3(-.14-.21*sin(b),.145*cos(b),0),.063,CHESTNUT)
		1: # Layered floor cushion
			soft(Vector3.UP*.097,.88,.17,.89,.16,ROSEWOOD)
			soft(Vector3.UP*.186,.91,.06,.91,.17,BRASS)
			soft(Vector3.UP*.265,.87,.13,.89,.16,CARMINE)
			orb(Vector3.UP*.338,.135,.06,.135,SILK)
		2: # Bonsai and a bronze pot
			soft(Vector3.UP*.137,.85,.267,.61,.12,MARINE)
			soft(Vector3.UP*.259,.89,.044,.65,.085,BRASS)
			soft(Vector3.UP*.282,.80,.026,.55,.084,TEA)
			var trunk:=Vector3(-.113,.671,0)
			rod(Vector3(.104,.25,0),trunk,.153,CHESTNUT)
			for i in 3:
				var branch:Vector3=[Vector3(-.281,.859,.067),Vector3(.219,1.086,-.076),Vector3(-.032,1.33,.07)][i]
				rod(trunk,branch,.111,CHESTNUT)
				for k in 6:
					var a:=k*2.39
					puff(branch+Vector3(.152*sin(a),.018*k,.112*cos(a)),.418,.27,.39,PINE.lightened(.045*k+.04*i))
		3: # Moon lantern
			soft(Vector3.UP*.08,.635,.151,.616,.074,CHESTNUT)
			rod(Vector3.UP*.131,Vector3.UP*1.14,.11,CEDAR)
			for y in [.22,.42,.90,1.03]:
				shape("post",Vector3.UP*y,Vector3(.143,.056,.143),BRASS)
			lampion(Vector3.UP*1.02,1.48)
			soft(Vector3.UP*1.91,.73,.11,.73,.036,LACQUER)
		4: # Day bed with a rolled quilt
			soft(Vector3.UP*.13,1.61,.237,2.1,.09,CHESTNUT)
			soft(Vector3(0,.57,-.976),1.59,1.04,.17,.067,CEDAR)
			soft(Vector3.UP*.329,1.51,.19,1.99,.1,PALE)
			soft(Vector3(0,.447,.27),1.53,.145,1.434,.11,LAGOON)
			soft(Vector3(0,.53,-.344),1.55,.09,.221,.044,GLASS)
			soft(Vector3(0,.53,-.747),1.073,.245,.452,.115,SILK)
			for j in 4:
				puff(Vector3((j-1.5)*.371,.526,.21),.296,.036,.185,GLASS,Vector3(0,.62,0))
		5: # Chest of flower seeds
			soft(Vector3.UP*.48,1.252,.94,.706,.067,CEDAR)
			soft(Vector3.UP*.999,1.334,.104,.732,.046,CHESTNUT)
			for i in 3:
				soft(Vector3(0,.18+i*.292,.352),1.143,.25,.063,.029,WOOD)
				for side in [-1,1]:orb(Vector3(.255*side,.18+i*.292,.407),.105,.124,.084,BRASS)
			for i in 3:preserve(0,4+i,Vector3(.372*(i-1),1.06,0),1.)
		6: # Low two-seat sofa
			soft(Vector3.UP*.243,1.792,.426,.962,.111,CHESTNUT)
			soft(Vector3(0,.65,-.374),1.86,.887,.234,.098,ROSEWOOD)
			for side in [-1,1]:
				soft(Vector3(.859*side,.499,0),.184,.65,.97,.074,ROSEWOOD)
				soft(Vector3(.384*side,.477,.094),.751,.29,.734,.123,CARMINE)
				soft(Vector3(.404*side,.816,-.136),.606,.521,.26,.11,SILK,Vector3(-.22,0,-.17*side))
		7: # Porcelain vase with seasonal flowers
			shape("post",Vector3.UP*.076,Vector3(.529,.15,.529),BRASS)
			orb(Vector3.UP*.405,.68,.674,.68,INDIGO)
			shape("post",Vector3.UP*.711,Vector3(.34,.249,.34),INDIGO)
			shape("post",Vector3.UP*.833,Vector3(.39,.066,.39),BRASS)
			for i in 5:
				var p:=Vector3(cos(2.4*i)*.31,1.11+.121*i,.25*sin(i*2.4))
				rod(Vector3.UP*.712,p,.043,TEA)
				rosette(i%3,p,.77)
		8: # Ikebana workbench
			for i in [-1,1]:
				for j in [-1,1]:rod(Vector3(.648*i,0,.313*j),Vector3(.648*i,.749,.313*j),.116,CHESTNUT)
			soft(Vector3.UP*.736,1.661,.138,.991,.062,WOOD)
			soft(Vector3(.234,.817,0),.823,.035,.71,.009,PALE)
			for i in 2:
				shape("post",Vector3(-.55,.943,(i-.5)*.368),Vector3(.24,.25,.24),MARINE)
				for j in 3:rod(Vector3(-.55,.966,(i-.5)*.368),Vector3(-.55+.103*(j-1),1.39,(i-.5)*.368),.047,CEDAR)
			rosette(0,Vector3(.29,.895,.036),.702,true)
		9: # Bamboo bookcase
			for side in [-1,1]:soft(Vector3(side*.61,.847,0),.131,1.688,.607,.035,CHESTNUT)
			for i in 4:
				soft(Vector3(0,i*.53+.109,0),1.35,.098,.641,.04,WOOD)
				if i<3:
					for k in 7:
						var height:=.26+.153*absf(sin(i*3.+k))
						var hue:Color=[LAGOON,LACQUER,ROSEWOOD,AMBER,INDIGO,TEA,PLUM][(k+i)%7]
						var p:=Vector3(-.453+k*.15,i*.53+.159+height*.5,.087)
						soft(p,.136,height,.361,.028,hue)
						soft(p+Vector3(0,height*.22,.187),.137,.031,.023,.009,SILK)

func companion(n:int)->void:
	if n==0:
		tabby()
		return
	var fur:Color=COATS[n]
	orb(Vector3(0,.31,-.02),.443,.446,.681,fur)
	orb(Vector3(0,.273,.101),.404,.339,.505,PALE)
	shape("post",Vector3(0,.422,.206),Vector3(.456,.092,.454),MARINE)
	var p:=Vector3(0,.611,.247)
	orb(p,.62,.537,.538,fur)
	orb(p+Vector3(0,-.077,.059),.572,.363,.455,PALE)
	for sign_x in [-1,1]:
		orb(p+Vector3(sign_x*.245,.021,.01),.207,.428,.278,CHESTNUT,Vector3(0,0,.316*sign_x))
		orb(p+Vector3(sign_x*.117,.106,.207),.094,.04,.055,PALE)
		var eye:=p+Vector3(sign_x*.118,.028,.235)
		orb(eye,.085,.11,.067,Color("#4b3022"))
		orb(eye+Vector3(-.011,.023,.032),.029,.032,.018,Color.WHITE)
		orb(p+Vector3(sign_x*.055,-.068,.235),.16,.135,.149,PALE)
		orb(p+Vector3(sign_x*.037,-.115,.281),.077,.021,.032,ASH,Vector3(0,0,.31*sign_x))
	orb(p+Vector3(0,-.132,.272),.073,.089,.056,CARMINE)
	orb(p+Vector3(0,-.04,.308),.079,.057,.058,ASH)
	orb(Vector3(0,.357,.413),.1,.105,.094,AMBER)
	orb(Vector3(.011,.374,.453),.041,.039,.028,SILK)
	orb(Vector3(0,.334,.454),.024,.029,.017,CHESTNUT)
func tail_mesh(n:int)->void:
	if n==0:
		tabby_tail()
		return
	var previous:=Vector3.ZERO
	for i in 7:
		var theta:float=(i+1)/7.
		var at:=Vector3(.046*sin(theta*3.3),theta*.533,-.243*sin(theta*2.66)-theta*.034)
		var color:Color=PALE if i>=5 else COATS[n]
		var width:=.126-.026*theta
		rod(previous,at,width,color)
		shape("petal",at,Vector3.ONE*width*1.1,color)
		previous=at
func limb(n:int)->void:
	if n==0:
		tabby_paw()
		return
	rod(Vector3.ZERO,Vector3.DOWN*.144,.131,COATS[n])
	orb(Vector3(0,-.156,.027),.16,.11,.184,PALE)
	for k in [-1,0,1]:shape("petal",Vector3(k*.042,-.166,.091),Vector3(.061,.076,.084),PALE)
func heart()->void:
	for side in [-1,1]:orb(Vector3(side*.069,.079,0),.19,.259,.095,CARMINE,Vector3(0,0,-side*.61))

# One continuous tabby coat. The stripes are colour gradients in the same
# surface as the fur and follow the spine, cheeks and animated tail.
const GINGER:=Color("#f5a657")
const MARMALADE:=Color("#be5726")
const MILK:=Color("#fff1d5")
const WALNUT_EYE:=Color("#462320")
func cat_ring(start:int,count:int)->void:
	for i in count:
		var j:=start+i
		var m:=start+(i+1)%count
		indices.append_array(PackedInt32Array([j,m,j+count,m,m+count,j+count]))

func cat_coat(head:bool)->void:
	var segments:=48 if head else 24
	var rows:=28 if head else 30
	var radius:=Vector3(.269,.217,.225) if head else Vector3(.202,.208,.371)
	var center:=Vector3.ZERO if head else Vector3(0,.307,-.021)
	for i in range(rows+1):
		var angle:float=lerpf(-1.568,1.568,float(i)/rows)
		var arc:=cos(angle)
		for j in segments:
			var t:=TAU*j/segments
			var q:=Vector3(cos(t)*arc,sin(angle),sin(t)*arc)
			if not head:q=Vector3(q.x,-q.z,q.y)
			var col:=GINGER
			var pale:=0.
			var stripe:=0.
			if head:
				var u:=absf(q.x)
				pale=smoothstep(-.046,.048,-q.y-.222+.506*exp(-33.*u*u))*smoothstep(-.412,.36,q.z)
				var mark:=absf(u-.33*smoothstep(.22,.96,q.y))
				stripe=(1.-smoothstep(.043,.112,minf(u,mark)))*smoothstep(.319,.688,q.y)*smoothstep(-.7,.45,q.z)
				if u>.62:
					var v:=absf(q.y-.138+.159*q.z)
					stripe=maxf(stripe,(1.-smoothstep(.033,.119,absf(v-.135)))*smoothstep(.57,.84,u))
			else:
				pale=smoothstep(-.20,.04,-q.y-.416+.484*q.z)
				var bar:=absf(fposmod(q.z+.163,.319)-.1595)
				stripe=(1.-smoothstep(.039,.099,bar))*smoothstep(.042,.82,q.y)*smoothstep(-.888,-.66,q.z)*(1.-smoothstep(.138,.368,q.z))
			col=col.lerp(MARMALADE,stripe).lerp(MILK,pale)
			verts.append(center+q*radius)
			normals.append((q/radius).normalized())
			colors.append(col.darkened(.138*(1.-q.y)*.5))
		if i:cat_ring(verts.size()-2*segments,segments)

func tabby()->void:
	cat_coat(false)
	shape("round",Vector3(0,.339,.203),Vector3(.334,.348,.337),MILK)
	shape("round",Vector3(0,.423,.204),Vector3(.423,.143,.43),Color("#c3282a"))
	orb(Vector3(0,.357,.413),.1,.105,.094,AMBER)
	orb(Vector3(.011,.374,.453),.041,.039,.028,SILK)
	orb(Vector3(0,.334,.454),.024,.029,.017,CHESTNUT)
	var first:=verts.size()
	cat_coat(true)
	for s in [-1,1]:
		# Tapered ears with a rolled edge and a recessed rose lining.
		for i in 10:
			var f:=i/9.
			var r:=pow(1.-f,.752)*(.42 if i==0 else 1.)
			for k in 18:
				var u:=cos(TAU*k/18.)
				var v:=sin(TAU*k/18.)
				var inward:=smoothstep(.63,.91,v)*(1.-smoothstep(.69,.92,f))*smoothstep(.23,.397,f)
				verts.append(Vector3(s*(.143+.081*f)+u*.106*r,.052+.253*f,.015-.072*f+v*.097*r-.023*inward))
				normals.append(Vector3(u,.41-.192*u*s,v+.15).normalized())
				colors.append(GINGER.lerp(Color("#dd6f55"),inward).lightened(.098*f))
			if i:cat_ring(verts.size()-36,18)
		# Closed smiling eyes, curved along the same surface as the cheek.
		for i in 13:
			var f:float=(i-6)/6.
			var x:float=.107*s+.059*f
			var y:=.021+.031*(1.-f*f)
			var r:=.014*sqrt(1.038-f*f)
			for j in 6:
				var t:=TAU*j/6.
				var h:=y+sin(t)*r
				var z:=.225*sqrt(1.-pow(x/.269,2)-pow(h/.217,2))
				verts.append(Vector3(x,h,z+.006+cos(t)*r))
				normals.append(Vector3(x,sin(t),cos(t)).normalized())
				colors.append(WALNUT_EYE)
			if i:cat_ring(verts.size()-12,6)
		shape("round",Vector3(s*.056,-.061,.193),Vector3(.139,.102,.107),MILK)
		for k in 2:
			rod(Vector3(s*.081,-.06,.233),Vector3(s*.313,-.101+.074*k,.185),.007,MILK)
		shape("round",Vector3(s*.028,-.081,.241),Vector3(.071,.014,.017),WALNUT_EYE,Vector3(0,0,.298*s))
	shape("round",Vector3(0,-.091,.221),Vector3(.061,.047,.042),Color("#e87168"))
	shape("round",Vector3(0,-.037,.241),Vector3(.069,.048,.048),Color("#9a3e38"))
	var lift:=Basis(Vector3.RIGHT,-.297)
	for i in range(first,verts.size()):
		verts[i]=Vector3(0,.608,.261)+lift*verts[i]
		normals[i]=lift*normals[i]

func tabby_tail()->void:
	for i in 31:
		var t:=minf(1.,i/26.)
		var arc:=2.56*t
		var at:=Vector3(.034*sin(arc),.56*t,-.267*sin(arc)-.022*t)
		var b:=Basis(Vector3.RIGHT,atan2(-.6835*cos(arc)-.022,.56))
		var tip:=maxf(.0,(i-26)*PI/8.)
		var color:=GINGER.lerp(MARMALADE,smoothstep(.04,.66,cos(6.*PI*t))).lerp(MILK,smoothstep(.748,.823,t))
		for j in 14:
			var a:=TAU*j/14.
			var p:=Vector3(cos(a)*cos(tip),sin(tip),sin(a)*cos(tip))
			verts.append(at+b*p*lerpf(.064,.074,t))
			normals.append(b*p)
			colors.append(color)
		if i:cat_ring(verts.size()-28,14)

func tabby_paw()->void:
	for row in [[-.205,.019,.02],[-.186,.066,.059],[-.133,.075,.068],[-.114,.073,.072],[-.073,.075,.076],[.012,.088,.087],[.071,.068,.071],[.096,.01,.011]]:
		for j in 14:
			var angle:=TAU*j/14.
			verts.append(Vector3(cos(angle)*row[1],row[0],sin(angle)*row[2]))
			normals.append(Vector3(cos(angle),row[0]+.089,sin(angle)).normalized())
			colors.append(MILK if row[0]<-.125 else GINGER)
		if verts.size()>14:cat_ring(verts.size()-28,14)
	shape("round",Vector3(0,-.15,.036),Vector3(.171,.125,.203),MILK)
	for k in [-1,0,1]:shape("round",Vector3(k*.045,-.166,.098),Vector3(.074,.085,.097),MILK)
