extends "res://scripts/procedural_meshes.gd"
const OAK := Color("#965f43")
const CREAM := Color("#ffe4b2")
const TEAL := Color("#359e91")
const TILE := Color("#df795e")
const STONE := Color("#9eaab6")
const BRASS := Color("#edb853")

func board(x: float, y: float, z: float, w: float, h: float, d: float, color: Color) -> void:
	slab(Vector3(x,y+h/2,z),w,d,h,minf(w,d)*.11,color.lightened(.13),color)

func pillar(x: float, z: float, h: float) -> void:
	board(x,h/2,z,.12,h,.12,OAK)

func pitched_roof(w: float, h: float, d: float, stripes: bool) -> void:
	for i in 8:
		var color := (CREAM if i%2 else TEAL) if stripes else TILE.lightened((i%3)*.035)
		var x := (i-3.5)*w/8
		for side in [-1,1]:
			shape("box",Vector3(x,h,side*d*.24),Vector3(w/8+.006,.12,d*.56),color,Vector3(side*.32,0,0))
		if stripes:
			shape("round",Vector3(x,h-.16,d*.50),Vector3(w/8,.30,.15),color)

func build(key: String) -> ArrayMesh:
	match key:
		"stall_base","warehouse":
			var stall := key=="stall_base"
			board(0,.1,0,2.4,.2,1.55,STONE)
			board(0,.58,0,2.18,.88,1.36,OAK if stall else Color("#eacba3"))
			for x in [-1.0,1.0]:
				for z in [-.61,.61]: pillar(x,z,2.05)
			if stall:
				board(0,1.05,0,2.45,.12,1.55,CREAM)
				for i in 3:
					board((i-1)*.68,1.15,.12,.58,.12,.63,OAK)
					for j in 3:
						shape("round",Vector3((i-1)*.68+(j-1)*.14,1.28,.17),Vector3(.22,.21,.23),PETALS[i])
			else:
				board(0,1.18,0,2.16,.65,1.33,CREAM)
				board(0,.78,.70,.70,1.32,.08,TEAL)
				for x in [-.74,.74]:
					board(x,1.07,.69,.36,.48,.08,Color("#577887"))
			pitched_roof(2.7,1.98,1.9,stall)
		"fountain","well":
			for i in 12:
				var a := i*TAU/12
				shape("box",Vector3(cos(a)*.78,.23,sin(a)*.78),Vector3(.24,.43,.45),STONE.lightened((i%3)*.05),Vector3(0,-a,0))
			shape("post",Vector3.UP*.15,Vector3(1.5,.18,1.5),Color("#70c9c4"))
			if key=="well":
				for x in [-.72,.72]: pillar(x,0,1.56)
				pitched_roof(1.94,1.59,1.56,false)
				shape("post",Vector3.UP*1.08,Vector3(.025,.75,.025),OAK)
				shape("post",Vector3.UP*.69,Vector3(.30,.28,.30),BRASS)
			else:
				shape("post",Vector3.UP*.55,Vector3(.32,.85,.32),STONE)
				shape("round",Vector3.UP*.96,Vector3(.96,.24,.96),CREAM)
				shape("round",Vector3.UP*1.2,Vector3(.18,.50,.18),Color("#a1dfda"))
		"apiary_hive":
			for i in 4:
				board(0,.12+i*.26,0,1.12-.04*i,.23,.88,BRASS.lightened(.07*(i%2)))
			board(0,.50,.45,.43,.09,.04,OAK)
			board(0,.42,.49,.59,.07,.24,CREAM)
			pitched_roof(1.29,1.13,1.06,false)
		"delivery_truck":
			board(0,.55,0,1.23,.26,2.72,OAK)
			board(0,1.12,-.50,1.3,1.08,1.7,TEAL)
			board(0,.91,.85,1.27,.65,.95,TILE)
			board(0,1.41,.84,1.18,.43,.82,Color("#81adae"))
			board(0,1.66,.84,1.32,.11,.92,CREAM)
			for side in [-1,1]:
				for z in [-.88,.85]:
					shape("post",Vector3(side*.64,.35,z),Vector3(.54,.18,.54),Color("#413d47"),Vector3(0,0,PI/2))
			for x in [-.44,.44]:
				shape("round",Vector3(x,.91,1.32),Vector3(.19,.15,.08),CREAM)
	return finish()
