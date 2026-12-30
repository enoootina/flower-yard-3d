extends "res://tests/cargo16.gd"

func advance60(seconds:int)->void:
	for tick in (seconds*60):
		x.works.tick(1.0/60.0)
		f.tick(1.0/60.0)

func run()->void:
	open()
	fixture()
	f.toggle(0)
	for i in [1,2]:
		f.buy()
		f.hire(i)
	x.data.stock={8:90,13:90,10:3}
	f.assign(0,8,true,0,true)
	advance60(3)
	f.assign(1,13,true,0,true)
	f.assign(2,12,false,0,false)
	advance60(60)
	reload_game()
	advance60(180)
	check(f.d.fleet[0].trips>0 and f.d.fleet[1].trips>0 and f.d.fleet[2].trips==1,"third truck gets its turn")
	check(x.works.stock(12)==12 and x.works.stock(10)==0,"apples reach ranch without stopping other routes")
	m.saving=false
	g.free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	if bad==0:print("PASS: fleet fairness across save and reload at 60 Hz")
	quit(1 if bad else 0)
