extends SceneTree
func _init():
	root.size=Vector2i(1280,720)
	var e=load("res://escenas/juego.tscn").instantiate(); root.add_child(e)
	await create_timer(0.8).timeout
	e._empezar()
	print("pos0 ",e.jugador.global_position," floor ",e.jugador.is_on_floor())
	var t=InputEventScreenTouch.new(); t.index=0; t.position=Vector2(150,560); t.pressed=true; print("root size ",root.size); root.push_input(t); print("tras push joy ",e.joy_touch)
	await create_timer(0.2).timeout
	print("joy_touch ",e.joy_touch)
	var d=InputEventScreenDrag.new(); d.index=0; d.position=Vector2(150,465); d.relative=Vector2(0,-95); root.push_input(d)
	await create_timer(0.2).timeout
	print("joy_vec ",e.joy_vec)
	await create_timer(2.0).timeout
	print("pos ",e.jugador.global_position," vel ",e.jugador.velocity," floor ",e.jugador.is_on_floor()," estado ",e.estado)
	quit()
