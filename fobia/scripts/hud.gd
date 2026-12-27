extends CanvasLayer
## El HUD de FOBIA con el ESQUEMA DE CONTROLES DE LA CASA (ley de
## Darrin): palanca abajo-izquierda 240×240 margen 28, II arriba-derecha
## 72×72, ACCIÓN 150×150 abajo-derecha con su rótulo, HONDA en la esquina
## (donde va CORRER en Jeshua, 160×160), PALO/LUZ/MALETÍN en la misma
## familia visual. Estilo de botón de la casa en todo.

var juego: Node

var palanca
var btn_accion: Button
var _lbl_accion: Label
var _btn_pausa: Button
var _btn_honda: Button
var _btn_palo: Button
var _btn_luz: Button
var _btn_maletin: Button
var _zona_mirada: Control
var _vida_lbl: Label
var _piedras_lbl: Label
var _bateria_lbl: Label
var _objetivo_lbl: Label
var _sub_lbl: Label
var _sub_panel: PanelContainer
var _aviso_lbl: Label
var _crosshair: Label

var capa_logo: Control
var _logo_tex: TextureRect
var _garra_tex: TextureRect
var capa_menu: Control
var capa_hud: Control
var _opciones_panel: PanelContainer
var _como_panel: PanelContainer
var _btn_calidad_menu: Button
var _pausa_panel: PanelContainer
var _btn_calidad_pausa: Button
var capa_fin: Control
var _fin_lbl: Label
var fade: ColorRect
var _parpado_sup: ColorRect
var _parpado_inf: ColorRect
var _vineta: TextureRect

func _etiqueta(texto: String, tam: int, color: Color, centro := true) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE  # decorativa: nunca come toques
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _boton(texto: String, tam: int, min_tam: Vector2) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_tam
	b.add_theme_font_size_override("font_size", tam)
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.10, 0.14, 0.26, 0.82)
	est.corner_radius_top_left = 14; est.corner_radius_top_right = 14
	est.corner_radius_bottom_left = 14; est.corner_radius_bottom_right = 14
	est.border_width_left = 2; est.border_width_top = 2
	est.border_width_right = 2; est.border_width_bottom = 2
	est.border_color = Color(1.0, 0.85, 0.55, 0.55)
	b.add_theme_stylebox_override("normal", est)
	var estp := est.duplicate() as StyleBoxFlat
	estp.bg_color = Color(0.85, 0.55, 0.20, 0.9)
	b.add_theme_stylebox_override("pressed", estp)
	return b

func _panel_central(titulo: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.anchor_left = 0.5; p.anchor_right = 0.5; p.anchor_top = 0.5; p.anchor_bottom = 0.5
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.05, 0.06, 0.10, 0.94)
	est.corner_radius_top_left = 16; est.corner_radius_top_right = 16
	est.corner_radius_bottom_left = 16; est.corner_radius_bottom_right = 16
	est.border_width_left = 2; est.border_width_top = 2
	est.border_width_right = 2; est.border_width_bottom = 2
	est.border_color = Color(1.0, 0.85, 0.55, 0.4)
	est.content_margin_left = 28; est.content_margin_right = 28
	est.content_margin_top = 22; est.content_margin_bottom = 22
	p.add_theme_stylebox_override("panel", est)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 14)
	p.add_child(caja)
	var t := _etiqueta(titulo, 30, Color(1.0, 0.85, 0.55))
	caja.add_child(t)
	p.set_meta("caja", caja)
	p.visible = false
	add_child(p)
	return p

func construir() -> void:
	_crear_logo()
	_crear_menu()
	_crear_hud()
	_crear_pausa()
	_crear_fin()
	# fundido y párpados por encima de todo
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	_parpado_sup = ColorRect.new()
	_parpado_sup.color = Color(0, 0, 0, 1)
	_parpado_sup.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_parpado_sup.offset_bottom = 0
	_parpado_sup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_parpado_sup)
	_parpado_inf = ColorRect.new()
	_parpado_inf.color = Color(0, 0, 0, 1)
	_parpado_inf.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_parpado_inf.offset_top = 0
	_parpado_inf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_parpado_inf)

# ---------------------------------------------------------------- logo
func _crear_logo() -> void:
	capa_logo = Control.new()
	capa_logo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(capa_logo)
	var fondo := ColorRect.new()
	fondo.color = Color(0.004, 0.004, 0.006)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa_logo.add_child(fondo)
	_logo_tex = TextureRect.new()
	_logo_tex.texture = load("res://logo_fobia2.png") as Texture2D
	_logo_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_logo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_logo_tex.modulate = Color(1, 1, 1, 0)
	capa_logo.add_child(_logo_tex)
	var humo := CPUParticles2D.new()
	humo.amount = 26
	humo.lifetime = 3.4
	humo.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	humo.emission_sphere_radius = 330.0
	humo.direction = Vector2(0, -1)
	humo.spread = 55.0
	humo.initial_velocity_min = 14.0
	humo.initial_velocity_max = 40.0
	humo.scale_amount_min = 1.6
	humo.scale_amount_max = 3.4
	humo.texture = load("res://textures/humo.png") as Texture2D
	humo.color = Color(0.05, 0.05, 0.07, 0.20)
	humo.position = Vector2(640, 400)
	capa_logo.add_child(humo)
	_garra_tex = TextureRect.new()
	_garra_tex.texture = load("res://textures/garra.png") as Texture2D
	# Esquina superior: el zarpazo nunca tapa «FOBIA II» (orden de Darrin).
	_garra_tex.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_garra_tex.offset_left = -330
	_garra_tex.offset_top = -30
	_garra_tex.offset_right = 30
	_garra_tex.offset_bottom = 250
	_garra_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_garra_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_garra_tex.modulate = Color(1, 1, 1, 0)
	# El logo nuevo ya trae sus garras en las esquinas; este overlay
	# duplicado se apaga para que nada cruce ni tape el texto.
	_garra_tex.visible = false
	capa_logo.add_child(_garra_tex)
	var saltar := Button.new()
	saltar.set_anchors_preset(Control.PRESET_FULL_RECT)
	saltar.modulate = Color(1, 1, 1, 0)
	saltar.focus_mode = Control.FOCUS_NONE
	saltar.pressed.connect(func() -> void: juego.saltar_intro())
	capa_logo.add_child(saltar)

func logo_set_alfa(a: float) -> void:
	_logo_tex.modulate = Color(1, 1, 1, a)

func garra_set_alfa(a: float) -> void:
	_garra_tex.modulate = Color(1, 1, 1, a)

# ---------------------------------------------------------------- menú
func _crear_menu() -> void:
	capa_menu = Control.new()
	capa_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(capa_menu)
	var fondo := TextureRect.new()
	fondo.texture = load("res://logo_fobia2.png") as Texture2D
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Logo subido: «FOBIA II» queda libre sobre los botones del menú.
	fondo.offset_top = -228
	fondo.offset_bottom = -228
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.modulate = Color(0.82, 0.82, 0.86, 1)
	capa_menu.add_child(fondo)
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	caja.anchor_left = 0.5; caja.anchor_right = 0.5
	caja.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caja.offset_top = -400; caja.offset_bottom = -36
	caja.add_theme_constant_override("separation", 12)
	capa_menu.add_child(caja)
	var bj := _boton("JUGAR", 26, Vector2(300, 58))
	bj.pressed.connect(func() -> void: juego.ui_jugar())
	caja.add_child(bj)
	var bp2 := _boton("PARTE 2: LA ESTACIÓN", 22, Vector2(340, 58))
	bp2.pressed.connect(func() -> void: juego.ui_parte2())
	caja.add_child(bp2)
	var bo := _boton("OPCIONES", 26, Vector2(300, 58))
	bo.pressed.connect(func() -> void: mostrar_opciones(true))
	caja.add_child(bo)
	var bc := _boton("CÓMO JUGAR", 26, Vector2(300, 58))
	bc.pressed.connect(func() -> void: mostrar_como(true))
	caja.add_child(bc)
	var bs := _boton("SALIR", 26, Vector2(300, 58))
	bs.pressed.connect(func() -> void: juego.ui_salir())
	caja.add_child(bs)
	var credito := _etiqueta("Creado por Darrin Rojas", 16, Color(1, 1, 1, 0.6))
	credito.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	credito.offset_left = -320; credito.offset_top = -40
	credito.offset_right = -20; credito.offset_bottom = -12
	capa_menu.add_child(credito)
	# panel de opciones
	_opciones_panel = _panel_central("OPCIONES")
	var ocaja := _opciones_panel.get_meta("caja") as VBoxContainer
	_btn_calidad_menu = _boton("CALIDAD: FLUIDA", 24, Vector2(320, 56))
	_btn_calidad_menu.pressed.connect(func() -> void: juego.ui_ciclar_calidad())
	ocaja.add_child(_btn_calidad_menu)
	var chk_n := CheckButton.new()
	chk_n.text = "Narrador"
	chk_n.button_pressed = true
	chk_n.focus_mode = Control.FOCUS_NONE
	chk_n.add_theme_font_size_override("font_size", 24)
	chk_n.toggled.connect(func(on: bool) -> void: juego.set_narrador(on))
	ocaja.add_child(chk_n)
	var chk_s := CheckButton.new()
	chk_s.text = "Sonido"
	chk_s.button_pressed = true
	chk_s.focus_mode = Control.FOCUS_NONE
	chk_s.add_theme_font_size_override("font_size", 24)
	chk_s.toggled.connect(func(on: bool) -> void: juego.set_sonido(on))
	ocaja.add_child(chk_s)
	var bv := _boton("VOLVER", 24, Vector2(320, 56))
	bv.pressed.connect(func() -> void: mostrar_opciones(false))
	ocaja.add_child(bv)
	# panel cómo jugar
	_como_panel = _panel_central("CÓMO JUGAR")
	var ccaja := _como_panel.get_meta("caja") as VBoxContainer
	var texto := _etiqueta("• Palanca izquierda: moverte. Arrastra a la derecha: mirar.\n• HONDA dispara piedras con la resortera. PALO golpea de cerca.\n• Los CARTELES muestran 5 símbolos en orden: dispara los\n  botones de las paredes EN ESE ORDEN para abrir la puerta.\n• La piedra que cae se recoge con ACCIÓN.\n• Cada 2 minutos muere la luz: enciende la LUZ del móvil\n  (su batería es el 2 %: cuídala).\n• Si el tren se para, suben las ratas: defiéndete con el PALO.\n• MALETÍN: ordena tus cosas como en la vieja escuela.\n• Llega al último vagón, resuelve la cabina y tira del freno.\n  Si mueres... despiertas en el primer vagón. El bucle sigue.", 20, Color(1.0, 0.97, 0.9), false)
	ccaja.add_child(texto)
	var bv2 := _boton("VOLVER", 24, Vector2(320, 56))
	bv2.pressed.connect(func() -> void: mostrar_como(false))
	ccaja.add_child(bv2)
	capa_menu.visible = false

func mostrar_opciones(on: bool) -> void:
	_opciones_panel.visible = on

func mostrar_como(on: bool) -> void:
	_como_panel.visible = on

func set_texto_calidad(t: String) -> void:
	_btn_calidad_menu.text = "CALIDAD: " + t
	_btn_calidad_pausa.text = "CALIDAD: " + t

# ----------------------------------------------------------------- HUD
func _crear_hud() -> void:
	capa_hud = Control.new()
	capa_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(capa_hud)
	# BORDES BORROSOS (orden de Darrin, como en «La flagelación»): viñeta
	# radial prerenderizada sobre la vista — centro nítido, bordes suaves
	# y oscuros. Es una textura, no un pase de blur: cuesta lo mismo en
	# BAJA que en ALTA. El juego sube su fuerza en apagones y con ratas.
	_vineta = TextureRect.new()
	_vineta.texture = load("res://textures/vineta.png") as Texture2D
	_vineta.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vineta.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vineta.stretch_mode = TextureRect.STRETCH_SCALE
	_vineta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vineta.modulate = Color(1, 1, 1, 0.8)
	capa_hud.add_child(_vineta)
	# zona de mirada: mitad derecha, DEBAJO de los botones
	_zona_mirada = Control.new()
	_zona_mirada.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_zona_mirada.anchor_left = 0.42
	_zona_mirada.mouse_filter = Control.MOUSE_FILTER_STOP
	_zona_mirada.gui_input.connect(_al_mirar)
	capa_hud.add_child(_zona_mirada)
	# palanca de la casa
	var PalancaScript := load("res://scripts/palanca.gd") as GDScript
	palanca = PalancaScript.new()
	palanca.name = "Palanca"
	palanca.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	palanca.offset_left = 28; palanca.offset_top = -268
	palanca.offset_right = 268; palanca.offset_bottom = -28
	capa_hud.add_child(palanca)
	# pausa II arriba-derecha (casa)
	_btn_pausa = _boton("II", 24, Vector2(72, 72))
	_btn_pausa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_btn_pausa.offset_left = -86; _btn_pausa.offset_top = 14
	_btn_pausa.offset_right = -14; _btn_pausa.offset_bottom = 86
	_btn_pausa.process_mode = Node.PROCESS_MODE_ALWAYS
	_btn_pausa.pressed.connect(func() -> void: juego.ui_pausa_toggle())
	capa_hud.add_child(_btn_pausa)
	# LUZ y MALETÍN bajo la pausa (misma familia 72×72)
	_btn_luz = _boton("LUZ", 18, Vector2(72, 72))
	_btn_luz.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_btn_luz.offset_left = -86; _btn_luz.offset_top = 96
	_btn_luz.offset_right = -14; _btn_luz.offset_bottom = 168
	_btn_luz.pressed.connect(func() -> void: juego.ui_luz())
	capa_hud.add_child(_btn_luz)
	_btn_maletin = _boton("MALETÍN", 13, Vector2(72, 72))
	_btn_maletin.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_btn_maletin.offset_left = -168; _btn_maletin.offset_top = 96
	_btn_maletin.offset_right = -96; _btn_maletin.offset_bottom = 168
	_btn_maletin.pressed.connect(func() -> void: juego.ui_maletin())
	capa_hud.add_child(_btn_maletin)
	# ACCIÓN con su rótulo (casa: 150×150)
	_lbl_accion = _etiqueta("", 20, Color(1.0, 0.9, 0.6))
	_lbl_accion.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_lbl_accion.offset_left = -360; _lbl_accion.offset_top = -252
	_lbl_accion.offset_right = -196; _lbl_accion.offset_bottom = -196
	capa_hud.add_child(_lbl_accion)
	btn_accion = _boton("ACCIÓN", 22, Vector2(150, 150))
	btn_accion.name = "BtnAccion"
	btn_accion.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_accion.offset_left = -352; btn_accion.offset_top = -196
	btn_accion.offset_right = -202; btn_accion.offset_bottom = -46
	btn_accion.pressed.connect(func() -> void: juego.ui_accion())
	capa_hud.add_child(btn_accion)
	# HONDA en la esquina (donde va CORRER en Jeshua: 160×160)
	_btn_honda = _boton("HONDA", 24, Vector2(160, 160))
	_btn_honda.name = "BtnHonda"
	_btn_honda.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_btn_honda.offset_left = -190; _btn_honda.offset_top = -190
	_btn_honda.offset_right = -30; _btn_honda.offset_bottom = -30
	_btn_honda.pressed.connect(func() -> void: juego.ui_honda())
	capa_hud.add_child(_btn_honda)
	# PALO sobre el racimo derecho
	_btn_palo = _boton("PALO", 22, Vector2(120, 120))
	_btn_palo.name = "BtnPalo"
	_btn_palo.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_btn_palo.offset_left = -330; _btn_palo.offset_top = -336
	_btn_palo.offset_right = -210; _btn_palo.offset_bottom = -216
	_btn_palo.pressed.connect(func() -> void: juego.ui_palo())
	capa_hud.add_child(_btn_palo)
	# estado arriba-izquierda
	var estado := VBoxContainer.new()
	estado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	estado.set_anchors_preset(Control.PRESET_TOP_LEFT)
	estado.offset_left = 18; estado.offset_top = 12
	estado.add_theme_constant_override("separation", 2)
	capa_hud.add_child(estado)
	_vida_lbl = _etiqueta("VIDA 100", 22, Color(1, 0.9, 0.85), false)
	estado.add_child(_vida_lbl)
	_piedras_lbl = _etiqueta("PIEDRAS 5", 22, Color(1, 0.9, 0.85), false)
	estado.add_child(_piedras_lbl)
	_bateria_lbl = _etiqueta("MÓVIL 2%", 22, Color(0.75, 0.85, 1), false)
	estado.add_child(_bateria_lbl)
	# objetivo arriba-centro (casa)
	var panel_obj := PanelContainer.new()
	panel_obj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_obj.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel_obj.anchor_left = 0.5; panel_obj.anchor_right = 0.5
	panel_obj.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel_obj.offset_top = 12
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.05, 0.06, 0.10, 0.72)
	est.corner_radius_top_left = 12; est.corner_radius_top_right = 12
	est.corner_radius_bottom_left = 12; est.corner_radius_bottom_right = 12
	est.content_margin_left = 18; est.content_margin_right = 18
	est.content_margin_top = 8; est.content_margin_bottom = 8
	panel_obj.add_theme_stylebox_override("panel", est)
	_objetivo_lbl = _etiqueta("", 20, Color(1.0, 0.95, 0.85))
	panel_obj.add_child(_objetivo_lbl)
	capa_hud.add_child(panel_obj)
	# punto de mira
	_crosshair = _etiqueta("·", 34, Color(1, 1, 1, 0.85))
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_crosshair.grow_vertical = Control.GROW_DIRECTION_BOTH
	capa_hud.add_child(_crosshair)
	# aviso central breve
	_aviso_lbl = _etiqueta("", 26, Color(1.0, 0.8, 0.5))
	_aviso_lbl.set_anchors_preset(Control.PRESET_CENTER)
	_aviso_lbl.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso_lbl.offset_top = 60; _aviso_lbl.offset_bottom = 110
	capa_hud.add_child(_aviso_lbl)
	# subtítulo del narrador (casa: abajo-centro)
	_sub_panel = PanelContainer.new()
	_sub_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub_panel.anchor_left = 0.5; _sub_panel.anchor_right = 0.5
	_sub_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_sub_panel.offset_top = -150; _sub_panel.offset_bottom = -96
	var ests := StyleBoxFlat.new()
	ests.bg_color = Color(0, 0, 0, 0.62)
	ests.corner_radius_top_left = 10; ests.corner_radius_top_right = 10
	ests.corner_radius_bottom_left = 10; ests.corner_radius_bottom_right = 10
	ests.content_margin_left = 16; ests.content_margin_right = 16
	ests.content_margin_top = 8; ests.content_margin_bottom = 8
	_sub_panel.add_theme_stylebox_override("panel", ests)
	_sub_lbl = _etiqueta("", 21, Color(1.0, 0.97, 0.9))
	_sub_lbl.custom_minimum_size = Vector2(760, 0)
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_panel.add_child(_sub_lbl)
	_sub_panel.visible = false
	capa_hud.add_child(_sub_panel)
	capa_hud.visible = false

func _al_mirar(evento: InputEvent) -> void:
	if evento is InputEventScreenDrag:
		juego.jugador_mirar((evento as InputEventScreenDrag).relative)
	elif evento is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		juego.jugador_mirar((evento as InputEventMouseMotion).relative)

# ---------------------------------------------------------------- pausa
func _crear_pausa() -> void:
	_pausa_panel = _panel_central("PAUSA")
	_pausa_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	var caja := _pausa_panel.get_meta("caja") as VBoxContainer
	var bc := _boton("CONTINUAR", 24, Vector2(300, 56))
	bc.process_mode = Node.PROCESS_MODE_ALWAYS
	bc.pressed.connect(func() -> void: juego.ui_continuar())
	caja.add_child(bc)
	_btn_calidad_pausa = _boton("CALIDAD: FLUIDA", 24, Vector2(300, 56))
	_btn_calidad_pausa.process_mode = Node.PROCESS_MODE_ALWAYS
	_btn_calidad_pausa.pressed.connect(func() -> void: juego.ui_ciclar_calidad())
	caja.add_child(_btn_calidad_pausa)
	var bm := _boton("SALIR AL MENÚ", 24, Vector2(300, 56))
	bm.process_mode = Node.PROCESS_MODE_ALWAYS
	bm.pressed.connect(func() -> void: juego.ui_volver_menu())
	caja.add_child(bm)

func mostrar_pausa(on: bool) -> void:
	_pausa_panel.visible = on

# ------------------------------------------------------------------ fin
func _crear_fin() -> void:
	capa_fin = Control.new()
	capa_fin.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Color(0.85, 0.87, 0.9, 1)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa_fin.add_child(fondo)
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_CENTER)
	caja.anchor_left = 0.5; caja.anchor_right = 0.5; caja.anchor_top = 0.5; caja.anchor_bottom = 0.5
	caja.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caja.grow_vertical = Control.GROW_DIRECTION_BOTH
	caja.add_theme_constant_override("separation", 16)
	capa_fin.add_child(caja)
	var t := _etiqueta("EL TREN SE DETUVO", 44, Color(0.08, 0.08, 0.12))
	caja.add_child(t)
	_fin_lbl = _etiqueta("", 22, Color(0.15, 0.15, 0.2))
	caja.add_child(_fin_lbl)
	var bm := _boton("VOLVER AL MENÚ", 24, Vector2(300, 58))
	bm.pressed.connect(func() -> void: juego.ui_volver_menu())
	caja.add_child(bm)
	capa_fin.visible = false
	add_child(capa_fin)

# ------------------------------------------------------------- interfaz
func set_modo(modo: String) -> void:
	capa_logo.visible = modo == "logo"
	capa_menu.visible = modo == "menu"
	capa_hud.visible = modo == "juego"
	capa_fin.visible = modo == "fin"
	if modo != "juego":
		_pausa_panel.visible = false

func set_accion(texto: String) -> void:
	_lbl_accion.text = texto
	btn_accion.visible = texto != ""
	_lbl_accion.visible = texto != ""

func set_estado(vida: int, piedras: int, bateria: float) -> void:
	_vida_lbl.text = "VIDA %d" % vida
	_piedras_lbl.text = "PIEDRAS %d" % piedras
	if bateria > 0.0:
		_bateria_lbl.text = "MÓVIL %.1f%%" % (bateria / 45.0 * 2.0)
	else:
		_bateria_lbl.text = "MÓVIL 0%"

func set_objetivo(t: String) -> void:
	_objetivo_lbl.text = t

func subtitulo(t: String, dur: float) -> void:
	_sub_lbl.text = t
	_sub_panel.visible = t != ""
	if t != "" and dur > 0.0:
		await get_tree().create_timer(dur).timeout
		if _sub_lbl.text == t:
			_sub_panel.visible = false

func aviso(t: String) -> void:
	_aviso_lbl.text = t
	await get_tree().create_timer(2.2).timeout
	if _aviso_lbl.text == t:
		_aviso_lbl.text = ""

func set_vineta(a: float) -> void:
	_vineta.modulate = Color(1, 1, 1, clampf(a, 0.0, 1.0))

func parpados(fraccion: float) -> void:
	# fraccion 0 = ojos abiertos; 1 = cerrados
	var h := 720.0 * 0.5 * clampf(fraccion, 0.0, 1.0)
	_parpado_sup.offset_bottom = h
	_parpado_inf.offset_top = -h

func set_honda_recargando(on: bool) -> void:
	_btn_honda.text = "···" if on else "HONDA"

func set_luz_activa(on: bool) -> void:
	_btn_luz.text = "LUZ ●" if on else "LUZ"
