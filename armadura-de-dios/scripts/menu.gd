extends Control

var panel_creditos: PanelContainer

func _ready() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0.08, 0.06, 0.16)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var bg := TextureRect.new()
	bg.texture = Util.tex("res://sprites/bg_bosque_lejos.png", 480, 270, Color(0.1, 0.15, 0.3))
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate.a = 0.5
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-110, -105)
	v.custom_minimum_size = Vector2(220, 210)
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var titulo := Label.new()
	titulo.text = "ARMADURA DE DIOS"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 30)
	v.add_child(titulo)
	var sub := Label.new()
	sub.text = "Efesios 6"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	v.add_child(sub)
	var btn_jugar := Button.new()
	btn_jugar.text = "Jugar"
	btn_jugar.pressed.connect(func():
		Util.play(self, "res://audio/click.wav", -10.0)
		Juego.nueva_partida()
		Juego.mundo_actual = 1
		get_tree().change_scene_to_file("res://nivel.tscn"))
	v.add_child(btn_jugar)
	if Juego.hay_partida():
		Juego.cargar()
		var btn_cont := Button.new()
		btn_cont.text = "Continuar (Mundo %d)" % Juego.mundo_desbloqueado
		btn_cont.pressed.connect(func():
			Util.play(self, "res://audio/click.wav", -10.0)
			Juego.mundo_actual = Juego.mundo_desbloqueado
			get_tree().change_scene_to_file("res://nivel.tscn"))
		v.add_child(btn_cont)
		for m in range(1, Juego.mundo_desbloqueado + 1):
			var bm := Button.new()
			bm.text = "Mundo %d" % m
			var mm := m
			bm.pressed.connect(func():
				Juego.mundo_actual = mm
				get_tree().change_scene_to_file("res://nivel.tscn"))
			v.add_child(bm)
	var btn_cred := Button.new()
	btn_cred.text = "Créditos"
	btn_cred.pressed.connect(func():
		Util.play(self, "res://audio/click.wav", -10.0)
		panel_creditos.visible = not panel_creditos.visible)
	v.add_child(btn_cred)
	panel_creditos = PanelContainer.new()
	panel_creditos.set_anchors_preset(Control.PRESET_CENTER)
	panel_creditos.position = Vector2(30, -60)
	panel_creditos.custom_minimum_size = Vector2(210, 120)
	panel_creditos.visible = false
	add_child(panel_creditos)
	var lbl := Label.new()
	lbl.text = "Ministerio Tiempo de Avivamiento\n\nDios te bendiga"
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_creditos.add_child(lbl)
