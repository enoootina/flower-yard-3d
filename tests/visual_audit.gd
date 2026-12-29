extends SceneTree
var game
func _initialize():
 call_deferred("run")
func shot(name):
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_jpg("/tmp/yard-shots/"+name+".jpg",.86)
func run():
 for region in 3:
  for lv in 7:
   var cfg:=ConfigFile.new()
   var sec:=mini(4,lv)
   var state={"level":lv,"sector":sec,"day":172. if lv in [3,5] else 36.,"fountain":3 if lv==6 else 0,"structures":{},"free":lv==6}
   if lv>=3:state.structures={"hive":true,"kettle":true}
   if lv>=4:state.structures.perfume=true
   var shops=[]
   for k in 8:shops.append([k<[1,4,5,6,8,8,8][lv],mini(3,lv+1),false,4])
   for key in ["campaign","shops","layout_version","florist","jam","goods"]:
    cfg.set_value("farm",key,{"campaign":state,"shops":shops,"layout_version":2,"florist":lv>=1,"jam":lv>=2,"goods":[5,4,6,4,2,4,0,1]}[key])
   cfg.set_value("atlas","region",region)
   cfg.save("user://visual-qa.cfg")
   game=load("res://scenes/garden.tscn").instantiate()
   game.trade_save_path="user://visual-qa.cfg"
   root.add_child(game)
   var m=game.market
   m.saving=false
   var positions=[game.bushes[0].position,m.MILL,m.loading_point(),m.facility_at("kettle"),m.facility_at("perfume"),m.stall(3),game.fountain_view.position]
   var at:Vector3=positions[lv]
   game.player.position=at+Vector3(.6,0,1.3)
   game.focus=at+Vector3.UP*.8
   game.position_camera()
   for n in 4:await process_frame
   await shot("r%d-l%d"%[region,lv+1])
   if lv==6:
    for page in ["Кампания","Управление","Заказы 📜","Экспедиции","Новый сезон","Таланты 💎","Достижения 🏆","Производство","Поставки","Лавки","Запасы","Настройки","Сводка дня","Двор","Люди и доставка","Сад и торговля","Площадь и вокзал"]:
     m.region_menu.show_page(page)
     await process_frame
     await shot("r%d-menu%d"%[region,["Кампания","Управление","Заказы 📜","Экспедиции","Новый сезон","Таланты 💎","Достижения 🏆","Производство","Поставки","Лавки","Запасы","Настройки","Сводка дня","Двор","Люди и доставка","Сад и торговля","Площадь и вокзал"].find(page)])
   game.free()
 quit()
