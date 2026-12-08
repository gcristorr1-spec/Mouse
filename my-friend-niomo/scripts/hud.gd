class_name HUD
extends CanvasLayer
## HUD + menú principal de «My Friend Ñiomo».
## Todo se construye por código en _ready() (sin .tscn).
## API (ver CONTRATO.md, sección «HUD + Menú»):
##   señales: jugar, salir, seguir_explorando
##   var palanca: Control (joystick táctil, visible solo en juego)
##   set_llamas(n, total) · set_objetivo(t) · aviso(t)
##   mostrar_menu() / ocultar_menu() · mostrar_victoria() / ocultar_victoria()
##   set_modo_juego(activo)

signal jugar
signal salir
signal seguir_explorando
signal reiniciar_mision
signal salir_al_menu
signal calidad_cambiada(nombre)

const PalancaScript := preload("res://scripts/palanca.gd")

var palanca: Control
## Opciones del menú (las lee el juego): sonido y vibración.
var sonido := true
var vibracion := true
## perfiles de calidad (v1.2.1): TRES niveles según el teléfono —
## BAJA (emergencia fluida para la gama más débil), FLUIDA (la clase
## Redmi 14C / Mali-G52) y ALTA (gama fuerte). El botón de OPCIONES y
## de PAUSA cicla BAJA → FLUIDA → ALTA; el juego aplica el cambio al
## recibir calidad_cambiada y la autodetección fija el arranque.
const NIVELES_CALIDAD := ["BAJA", "FLUIDA", "ALTA"]
var calidad := "FLUIDA"
var _btns_calidad: Array = []

func refrescar_calidad() -> void:
	for bb in _btns_calidad:
		(bb as Button).text = "Calidad: " + calidad

func _boton_calidad() -> Button:
	var b := Button.new()
	b.text = "Calidad: " + calidad
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(func() -> void:
		var i := NIVELES_CALIDAD.find(calidad)
		calidad = NIVELES_CALIDAD[(i + 1) % NIVELES_CALIDAD.size()]
		refrescar_calidad()
		calidad_cambiada.emit(calidad))
	_btns_calidad.append(b)
	return b
## Botón CORRER mantenido pulsado (lo lee el juego cada frame).
var corriendo := false
## Botones de acción de un toque (los consume el juego y los limpia).
var salto_pedido := false
var accion_pedida := false

var _panel_objetivo: PanelContainer
var _btn_correr: Button
var _btn_saltar: Button
var _btn_accion: Button
var _panel_opciones: PanelContainer
var _panel_ayuda: PanelContainer
var _t_menu := 0.0
var _lbl_objetivo: Label
var _lbl_llamas: Label
var _lbl_aviso: Label
var _menu: Control
var _lbl_titulo: Label
var _victoria: Control
var _aviso_tween: Tween

var _llamas: int = 0
var _total_llamas: int = 10

# --- pausa (v1.1) ---
var _btn_pausa: Button
var _panel_pausa: PanelContainer
var en_pausa := false
var _modo_juego := false

# --- flecha guía de misión (v1.1) ---
var _flecha: Control
var _flecha_tri: Label
var _flecha_lbl: Label
## Ángulo en pantalla (radianes, 0 = derecha, horario positivo) y
## distancia en metros al objetivo que marca la flecha. Los fija el
## juego con set_flecha(); las pruebas los consultan.
var flecha_angulo := 0.0
var flecha_distancia := 0.0
var flecha_visible := false

# --- brillo del botón ACCIÓN junto a una llama apagada (v1.1) ---
var accion_brillo := false
var _t_hud := 0.0


func _ready() -> void:
	layer = 5
	_crear_palanca()
	_crear_boton_correr()
	_crear_botones_accion()
	_crear_panel_objetivo()
	_crear_aviso()
	_crear_menu()
	_crear_paneles_menu()
	_crear_victoria()
	_crear_pausa()
	_crear_flecha()
	set_llamas(0, 10)
	set_modo_juego(false)
	mostrar_menu()

func _process(delta: float) -> void:
	_t_hud += delta
	# título del menú con vida: pulso suave de escala
	if _menu.visible:
		_t_menu += delta
		if _lbl_titulo.pivot_offset == Vector2.ZERO and _lbl_titulo.size.x > 0.0:
			_lbl_titulo.pivot_offset = _lbl_titulo.size * 0.5
		var s := 1.0 + 0.022 * sin(_t_menu * 2.0)
		_lbl_titulo.scale = Vector2(s, s)
		_lbl_titulo.modulate = Color(1, 1, 1, 0.92 + 0.08 * sin(_t_menu * 3.1))
	# ACCIÓN brilla cuando Ñiomo está junto a una llama por encender
	if _btn_accion.visible:
		if accion_brillo:
			var p := 0.5 + 0.5 * sin(_t_hud * 6.0)
			_btn_accion.modulate = Color(1.0, 0.82 + 0.18 * p, 0.45 + 0.3 * p)
			var es := 1.0 + 0.10 * p
			_btn_accion.scale = Vector2(es, es)
		elif _btn_accion.modulate != Color.WHITE or _btn_accion.scale != Vector2.ONE:
			_btn_accion.modulate = Color.WHITE
			_btn_accion.scale = Vector2.ONE

func _crear_boton_correr() -> void:
	_btn_correr = Button.new()
	_btn_correr.name = "BtnCorrer"
	_btn_correr.text = "CORRER"
	_btn_correr.focus_mode = Control.FOCUS_NONE
	_btn_correr.add_theme_font_size_override("font_size", 24)
	_btn_correr.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_btn_correr.offset_left = -190.0
	_btn_correr.offset_top = -190.0
	_btn_correr.offset_right = -30.0
	_btn_correr.offset_bottom = -30.0
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.85, 0.45, 0.15, 0.55)
	est.corner_radius_top_left = 80
	est.corner_radius_top_right = 80
	est.corner_radius_bottom_left = 80
	est.corner_radius_bottom_right = 80
	_btn_correr.add_theme_stylebox_override("normal", est)
	var est_p := est.duplicate() as StyleBoxFlat
	est_p.bg_color = Color(1.0, 0.6, 0.2, 0.85)
	_btn_correr.add_theme_stylebox_override("pressed", est_p)
	_btn_correr.button_down.connect(func() -> void: corriendo = true)
	_btn_correr.button_up.connect(func() -> void: corriendo = false)
	_btn_correr.visible = false
	add_child(_btn_correr)

func _boton_redondo(nombre: String, texto: String, ol: float, ot: float, orr: float, ob: float, col: Color, col_p: Color) -> Button:
	var b := Button.new()
	b.name = nombre
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 23)
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.offset_left = ol
	b.offset_top = ot
	b.offset_right = orr
	b.offset_bottom = ob
	var est := StyleBoxFlat.new()
	est.bg_color = col
	est.corner_radius_top_left = 80
	est.corner_radius_top_right = 80
	est.corner_radius_bottom_left = 80
	est.corner_radius_bottom_right = 80
	est.border_width_left = 3
	est.border_width_top = 3
	est.border_width_right = 3
	est.border_width_bottom = 3
	est.border_color = Color(1, 1, 1, 0.35)
	b.add_theme_stylebox_override("normal", est)
	var est_p := est.duplicate() as StyleBoxFlat
	est_p.bg_color = col_p
	b.add_theme_stylebox_override("pressed", est_p)
	b.visible = false
	add_child(b)
	return b

## Cluster derecho tipo shooter móvil: CORRER abajo, SALTAR a su
## izquierda (grande) y ACCIÓN arriba: pulgares sin tapar a Ñiomo.
func _crear_botones_accion() -> void:
	_btn_saltar = _boton_redondo("BtnSaltar", "SALTAR", -388, -188, -208, -28,
		Color(0.25, 0.62, 0.3, 0.55), Color(0.35, 0.8, 0.4, 0.85))
	_btn_saltar.button_down.connect(func() -> void: salto_pedido = true)
	_btn_accion = _boton_redondo("BtnAccion", "ACCIÓN", -188, -368, -38, -218,
		Color(0.85, 0.65, 0.2, 0.55), Color(1.0, 0.8, 0.3, 0.85))
	_btn_accion.button_down.connect(func() -> void: accion_pedida = true)


# ---------------------------------------------------------------- palanca
func _crear_palanca() -> void:
	palanca = PalancaScript.new()
	palanca.name = "Palanca"
	palanca.custom_minimum_size = Vector2(240, 240)
	# Anclada abajo-izquierda: posición (28, -268) desde la esquina inferior.
	palanca.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	palanca.offset_left = 28.0
	palanca.offset_top = -268.0
	palanca.offset_right = 28.0 + 240.0
	palanca.offset_bottom = -268.0 + 240.0
	palanca.visible = false
	add_child(palanca)


# ------------------------------------------------------- panel de objetivo
func _crear_panel_objetivo() -> void:
	_panel_objetivo = PanelContainer.new()
	_panel_objetivo.name = "PanelObjetivo"
	_panel_objetivo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_panel_objetivo.anchor_left = 0.5
	_panel_objetivo.anchor_right = 0.5
	_panel_objetivo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel_objetivo.offset_top = 14.0

	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.05, 0.05, 0.1, 0.55)
	estilo.corner_radius_top_left = 12
	estilo.corner_radius_top_right = 12
	estilo.corner_radius_bottom_left = 12
	estilo.corner_radius_bottom_right = 12
	estilo.content_margin_left = 22.0
	estilo.content_margin_right = 22.0
	estilo.content_margin_top = 10.0
	estilo.content_margin_bottom = 10.0
	_panel_objetivo.add_theme_stylebox_override("panel", estilo)

	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 2)
	_panel_objetivo.add_child(caja)

	_lbl_objetivo = Label.new()
	_lbl_objetivo.name = "LblObjetivo"
	_lbl_objetivo.text = "Enciende las 10 llamas de los paisajes"
	_lbl_objetivo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_objetivo.add_theme_font_size_override("font_size", 24)
	_lbl_objetivo.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	caja.add_child(_lbl_objetivo)

	_lbl_llamas = Label.new()
	_lbl_llamas.name = "LblLlamas"
	_lbl_llamas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_llamas.add_theme_font_size_override("font_size", 26)
	_lbl_llamas.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	caja.add_child(_lbl_llamas)

	_panel_objetivo.visible = false
	add_child(_panel_objetivo)


# ------------------------------------------------------------------ aviso
func _crear_aviso() -> void:
	_lbl_aviso = Label.new()
	_lbl_aviso.name = "LblAviso"
	_lbl_aviso.set_anchors_preset(Control.PRESET_CENTER)
	_lbl_aviso.anchor_left = 0.5
	_lbl_aviso.anchor_right = 0.5
	_lbl_aviso.anchor_top = 0.5
	_lbl_aviso.anchor_bottom = 0.5
	_lbl_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_lbl_aviso.grow_vertical = Control.GROW_DIRECTION_BOTH
	_lbl_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_aviso.add_theme_font_size_override("font_size", 34)
	_lbl_aviso.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
	_lbl_aviso.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	_lbl_aviso.add_theme_constant_override("shadow_offset_x", 2)
	_lbl_aviso.add_theme_constant_override("shadow_offset_y", 2)
	_lbl_aviso.visible = false
	add_child(_lbl_aviso)


## Muestra un mensaje centrado; se desvanece y se oculta a los 2.5 s.
func aviso(t: String) -> void:
	_lbl_aviso.text = t
	_lbl_aviso.modulate.a = 1.0
	_lbl_aviso.visible = true
	if _aviso_tween and _aviso_tween.is_valid():
		_aviso_tween.kill()
	_aviso_tween = create_tween()
	_aviso_tween.tween_interval(2.0)
	_aviso_tween.tween_property(_lbl_aviso, "modulate:a", 0.0, 0.5)
	_aviso_tween.tween_callback(func() -> void: _lbl_aviso.visible = false)


# ------------------------------------------------------------------- menú
func _crear_menu() -> void:
	_menu = Control.new()
	_menu.name = "Menu"
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_menu)

	var fondo := ColorRect.new()
	fondo.color = Color(0.02, 0.03, 0.08, 0.35)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(centro)

	var caja := VBoxContainer.new()
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_theme_constant_override("separation", 22)
	centro.add_child(caja)

	_lbl_titulo = Label.new()
	_lbl_titulo.text = "MY FRIEND ÑIOMO"
	_lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_titulo.add_theme_font_size_override("font_size", 76)
	_lbl_titulo.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	_lbl_titulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	_lbl_titulo.add_theme_constant_override("shadow_offset_x", 4)
	_lbl_titulo.add_theme_constant_override("shadow_offset_y", 4)
	caja.add_child(_lbl_titulo)

	var subtitulo := Label.new()
	subtitulo.text = "Ñiomo, el elfo · Diez paisajes, diez llamas"
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitulo.add_theme_font_size_override("font_size", 30)
	subtitulo.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	caja.add_child(subtitulo)

	var btn_jugar := Button.new()
	btn_jugar.text = "JUGAR"
	btn_jugar.custom_minimum_size = Vector2(300, 76)
	btn_jugar.focus_mode = Control.FOCUS_NONE
	btn_jugar.add_theme_font_size_override("font_size", 34)
	btn_jugar.pressed.connect(func() -> void: jugar.emit())
	caja.add_child(btn_jugar)
	_boton_vivo(btn_jugar)

	var btn_ayuda := Button.new()
	btn_ayuda.text = "CÓMO JUGAR"
	btn_ayuda.custom_minimum_size = Vector2(300, 60)
	btn_ayuda.focus_mode = Control.FOCUS_NONE
	btn_ayuda.add_theme_font_size_override("font_size", 26)
	btn_ayuda.pressed.connect(func() -> void:
		_panel_ayuda.visible = not _panel_ayuda.visible
		_panel_opciones.visible = false)
	caja.add_child(btn_ayuda)
	_boton_vivo(btn_ayuda)

	var btn_opciones := Button.new()
	btn_opciones.text = "OPCIONES"
	btn_opciones.custom_minimum_size = Vector2(300, 60)
	btn_opciones.focus_mode = Control.FOCUS_NONE
	btn_opciones.add_theme_font_size_override("font_size", 26)
	btn_opciones.pressed.connect(func() -> void:
		_panel_opciones.visible = not _panel_opciones.visible
		_panel_ayuda.visible = false)
	caja.add_child(btn_opciones)
	_boton_vivo(btn_opciones)

	var btn_salir := Button.new()
	btn_salir.text = "SALIR"
	btn_salir.custom_minimum_size = Vector2(300, 60)
	btn_salir.focus_mode = Control.FOCUS_NONE
	btn_salir.add_theme_font_size_override("font_size", 26)
	btn_salir.pressed.connect(func() -> void: salir.emit())
	caja.add_child(btn_salir)
	_boton_vivo(btn_salir)

## Botones con vida: crecen un poco al pasar el dedo/ratón y al pulsar.
func _boton_vivo(b: Button) -> void:
	b.pivot_offset = b.custom_minimum_size * 0.5
	b.mouse_entered.connect(func() -> void:
		var tw := create_tween()
		tw.tween_property(b, "scale", Vector2(1.06, 1.06), 0.12))
	b.mouse_exited.connect(func() -> void:
		var tw := create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.15))
	b.button_down.connect(func() -> void:
		var tw := create_tween()
		tw.tween_property(b, "scale", Vector2(0.94, 0.94), 0.06))
	b.button_up.connect(func() -> void:
		var tw := create_tween()
		tw.tween_property(b, "scale", Vector2(1.06, 1.06), 0.1))

func _panel_menu(titulo: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.04, 0.05, 0.1, 0.88)
	estilo.corner_radius_top_left = 16
	estilo.corner_radius_top_right = 16
	estilo.corner_radius_bottom_left = 16
	estilo.corner_radius_bottom_right = 16
	estilo.content_margin_left = 30.0
	estilo.content_margin_right = 30.0
	estilo.content_margin_top = 22.0
	estilo.content_margin_bottom = 22.0
	panel.add_theme_stylebox_override("panel", estilo)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 12)
	panel.add_child(caja)
	var t := Label.new()
	t.text = titulo
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 30)
	t.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	caja.add_child(t)
	panel.visible = false
	panel.set_meta("caja", caja)
	add_child(panel)
	return panel

func _crear_paneles_menu() -> void:
	_panel_ayuda = _panel_menu("CÓMO JUGAR")
	var caja_a: VBoxContainer = _panel_ayuda.get_meta("caja")
	var texto := Label.new()
	texto.text = "• Mueve a Ñiomo con la palanca de la izquierda (o WASD / flechas).\n• Mantén CORRER (o Mayús) para correr y pulsa SALTAR (o Espacio) para saltar.\n• Acércate a un farol y pulsa ACCIÓN (o E) para encender su llama.\n• Las puertas se abren al completar la misión del mundo anterior.\n• En Nieve Alta vive un trol gigante: si te ve, corre a un árbol hueco y escóndete.\n  Cuando se rinda, se dormirá bajo su pino: esa es tu ventana segura.\n• Enciende las 10 llamas para que amanezca la gran celebración."
	texto.add_theme_font_size_override("font_size", 22)
	texto.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	caja_a.add_child(texto)
	var cerrar_a := Button.new()
	cerrar_a.text = "CERRAR"
	cerrar_a.focus_mode = Control.FOCUS_NONE
	cerrar_a.pressed.connect(func() -> void: _panel_ayuda.visible = false)
	caja_a.add_child(cerrar_a)

	_panel_opciones = _panel_menu("OPCIONES")
	var caja_o: VBoxContainer = _panel_opciones.get_meta("caja")
	var chk_sonido := CheckButton.new()
	chk_sonido.text = "Sonido"
	chk_sonido.button_pressed = sonido
	chk_sonido.focus_mode = Control.FOCUS_NONE
	chk_sonido.add_theme_font_size_override("font_size", 24)
	chk_sonido.toggled.connect(func(on: bool) -> void:
		sonido = on
		AudioServer.set_bus_mute(0, not on))
	caja_o.add_child(chk_sonido)
	var chk_vib := CheckButton.new()
	chk_vib.text = "Vibración"
	chk_vib.button_pressed = vibracion
	chk_vib.focus_mode = Control.FOCUS_NONE
	chk_vib.add_theme_font_size_override("font_size", 24)
	chk_vib.toggled.connect(func(on: bool) -> void: vibracion = on)
	caja_o.add_child(chk_vib)
	caja_o.add_child(_boton_calidad())
	var cerrar_o := Button.new()
	cerrar_o.text = "CERRAR"
	cerrar_o.focus_mode = Control.FOCUS_NONE
	cerrar_o.pressed.connect(func() -> void: _panel_opciones.visible = false)
	caja_o.add_child(cerrar_o)


func mostrar_menu(nombre_juego: String = "") -> void:
	if nombre_juego != "":
		_lbl_titulo.text = nombre_juego.to_upper()
	_menu.visible = true


func ocultar_menu() -> void:
	_menu.visible = false
	_panel_ayuda.visible = false
	_panel_opciones.visible = false


# --------------------------------------------------------------- victoria
func _crear_victoria() -> void:
	_victoria = Control.new()
	_victoria.name = "Victoria"
	_victoria.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victoria.mouse_filter = Control.MOUSE_FILTER_STOP
	_victoria.visible = false
	add_child(_victoria)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victoria.add_child(centro)

	var panel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.05, 0.05, 0.1, 0.78)
	estilo.corner_radius_top_left = 16
	estilo.corner_radius_top_right = 16
	estilo.corner_radius_bottom_left = 16
	estilo.corner_radius_bottom_right = 16
	estilo.content_margin_left = 36.0
	estilo.content_margin_right = 36.0
	estilo.content_margin_top = 28.0
	estilo.content_margin_bottom = 28.0
	panel.add_theme_stylebox_override("panel", estilo)
	centro.add_child(panel)

	var caja := VBoxContainer.new()
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_theme_constant_override("separation", 18)
	panel.add_child(caja)

	var titulo := Label.new()
	titulo.text = "¡LAS DIEZ LLAMAS BRILLAN!"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 44)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	caja.add_child(titulo)

	var texto := Label.new()
	texto.text = "La aldea y sus paisajes resplandecen. Gracias por encender cada farol."
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(560, 0)
	texto.add_theme_font_size_override("font_size", 24)
	texto.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	caja.add_child(texto)

	var btn_seguir := Button.new()
	btn_seguir.text = "SEGUIR EXPLORANDO"
	btn_seguir.custom_minimum_size = Vector2(320, 68)
	btn_seguir.focus_mode = Control.FOCUS_NONE
	btn_seguir.add_theme_font_size_override("font_size", 26)
	btn_seguir.pressed.connect(func() -> void: seguir_explorando.emit())
	caja.add_child(btn_seguir)


func mostrar_victoria() -> void:
	_victoria.visible = true


func ocultar_victoria() -> void:
	_victoria.visible = false


# ------------------------------------------------------------------ pausa
## Botón «II» arriba a la derecha y su panel. Botón y panel funcionan
## con el árbol en pausa (PROCESS_MODE_ALWAYS); el resto del HUD se
## congela, como debe ser.
func _crear_pausa() -> void:
	_btn_pausa = Button.new()
	_btn_pausa.name = "BtnPausa"
	_btn_pausa.text = "II"
	_btn_pausa.focus_mode = Control.FOCUS_NONE
	_btn_pausa.add_theme_font_size_override("font_size", 26)
	_btn_pausa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_btn_pausa.offset_left = -86.0
	_btn_pausa.offset_top = 14.0
	_btn_pausa.offset_right = -14.0
	_btn_pausa.offset_bottom = 86.0
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.05, 0.05, 0.1, 0.55)
	est.corner_radius_top_left = 36
	est.corner_radius_top_right = 36
	est.corner_radius_bottom_left = 36
	est.corner_radius_bottom_right = 36
	est.border_width_left = 3
	est.border_width_top = 3
	est.border_width_right = 3
	est.border_width_bottom = 3
	est.border_color = Color(1, 1, 1, 0.35)
	_btn_pausa.add_theme_stylebox_override("normal", est)
	var est_p := est.duplicate() as StyleBoxFlat
	est_p.bg_color = Color(0.3, 0.3, 0.4, 0.85)
	_btn_pausa.add_theme_stylebox_override("pressed", est_p)
	_btn_pausa.process_mode = Node.PROCESS_MODE_ALWAYS
	_btn_pausa.visible = false
	_btn_pausa.pressed.connect(func() -> void:
		if en_pausa:
			reanudar()
		else:
			pausar())
	add_child(_btn_pausa)

	_panel_pausa = _panel_menu("PAUSA")
	_panel_pausa.name = "PanelPausa"
	_panel_pausa.process_mode = Node.PROCESS_MODE_ALWAYS
	var caja_p: VBoxContainer = _panel_pausa.get_meta("caja")
	var btn_cont := Button.new()
	btn_cont.text = "CONTINUAR"
	btn_cont.custom_minimum_size = Vector2(300, 60)
	btn_cont.focus_mode = Control.FOCUS_NONE
	btn_cont.add_theme_font_size_override("font_size", 26)
	btn_cont.pressed.connect(func() -> void: reanudar())
	caja_p.add_child(btn_cont)
	var btn_rein := Button.new()
	btn_rein.text = "REINICIAR MISIÓN"
	btn_rein.custom_minimum_size = Vector2(300, 60)
	btn_rein.focus_mode = Control.FOCUS_NONE
	btn_rein.add_theme_font_size_override("font_size", 26)
	btn_rein.pressed.connect(func() -> void:
		reanudar()
		reiniciar_mision.emit())
	caja_p.add_child(btn_rein)
	var chk_son := CheckButton.new()
	chk_son.text = "Sonido"
	chk_son.button_pressed = sonido
	chk_son.focus_mode = Control.FOCUS_NONE
	chk_son.add_theme_font_size_override("font_size", 24)
	chk_son.toggled.connect(func(on: bool) -> void:
		sonido = on
		AudioServer.set_bus_mute(0, not on))
	caja_p.add_child(chk_son)
	var chk_vib := CheckButton.new()
	chk_vib.text = "Vibración"
	chk_vib.button_pressed = vibracion
	chk_vib.focus_mode = Control.FOCUS_NONE
	chk_vib.add_theme_font_size_override("font_size", 24)
	chk_vib.toggled.connect(func(on: bool) -> void: vibracion = on)
	caja_p.add_child(chk_vib)
	caja_p.add_child(_boton_calidad())
	var btn_menu := Button.new()
	btn_menu.text = "SALIR AL MENÚ"
	btn_menu.custom_minimum_size = Vector2(300, 60)
	btn_menu.focus_mode = Control.FOCUS_NONE
	btn_menu.add_theme_font_size_override("font_size", 26)
	btn_menu.pressed.connect(func() -> void:
		reanudar()
		salir_al_menu.emit())
	caja_p.add_child(btn_menu)


func pausar() -> void:
	if en_pausa or not _modo_juego:
		return
	en_pausa = true
	_panel_pausa.visible = true
	get_tree().paused = true


func reanudar() -> void:
	if not en_pausa:
		return
	en_pausa = false
	_panel_pausa.visible = false
	get_tree().paused = false


# ------------------------------------------------------------- flecha guía
## Flecha que apunta al objetivo de la misión actual, con la distancia.
## Vive bajo el panel de objetivo; la rota el juego vía set_flecha().
func _crear_flecha() -> void:
	_flecha = Control.new()
	_flecha.name = "FlechaGuia"
	_flecha.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_flecha.anchor_left = 0.5
	_flecha.anchor_right = 0.5
	_flecha.offset_left = -45.0
	_flecha.offset_right = 45.0
	_flecha.offset_top = 118.0
	_flecha.offset_bottom = 208.0
	_flecha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flecha_tri = Label.new()
	_flecha_tri.text = "▲"
	_flecha_tri.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flecha_tri.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_flecha_tri.add_theme_font_size_override("font_size", 46)
	_flecha_tri.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
	_flecha_tri.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_flecha_tri.add_theme_constant_override("shadow_offset_x", 2)
	_flecha_tri.add_theme_constant_override("shadow_offset_y", 2)
	_flecha_tri.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flecha_tri.offset_bottom = -28.0
	_flecha_tri.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flecha.add_child(_flecha_tri)
	_flecha_lbl = Label.new()
	_flecha_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flecha_lbl.add_theme_font_size_override("font_size", 20)
	_flecha_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	_flecha_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_flecha_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_flecha_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_flecha_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flecha_lbl.offset_top = 58.0
	_flecha_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flecha.add_child(_flecha_lbl)
	_flecha.visible = false
	add_child(_flecha)


## Fija la flecha: visible, ángulo de pantalla (rad) y distancia (m).
func set_flecha(visible_: bool, angulo: float, distancia: float) -> void:
	flecha_visible = visible_
	flecha_angulo = angulo
	flecha_distancia = distancia
	_flecha.visible = visible_ and _modo_juego
	if visible_:
		if _flecha_tri.pivot_offset == Vector2.ZERO and _flecha_tri.size.x > 0.0:
			_flecha_tri.pivot_offset = _flecha_tri.size * 0.5
		_flecha_tri.rotation = angulo + PI / 2.0
		_flecha_lbl.text = "%d m" % int(round(distancia))


# -------------------------------------------------------------------- API
## Muestra u oculta la palanca y el panel de objetivo según el modo.
func set_modo_juego(activo: bool) -> void:
	_modo_juego = activo
	palanca.visible = activo
	_panel_objetivo.visible = activo
	_btn_correr.visible = activo
	_btn_saltar.visible = activo
	_btn_accion.visible = activo
	_btn_pausa.visible = activo
	_flecha.visible = activo and flecha_visible
	if not activo:
		if en_pausa:
			reanudar()
		corriendo = false
		salto_pedido = false
		accion_pedida = false
		accion_brillo = false


func set_llamas(n: int, total: int) -> void:
	_llamas = n
	_total_llamas = total
	var estrellas := ""
	for i in range(total):
		estrellas += "★" if i < n else "☆"
	_lbl_llamas.text = "%s  Llamas %d/%d" % [estrellas, n, total]


func set_objetivo(t: String) -> void:
	_lbl_objetivo.text = t
