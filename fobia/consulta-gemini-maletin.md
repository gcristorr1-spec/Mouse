Actúas como revisor senior de código GDScript (Godot 4.7.2). Revisa la LÓGICA DE MALETÍN, MEJORAS Y GUARDADO de FOBIA buscando casos borde: el maletín es una retícula de 8×5 (maletin.gd); los objetos se apilan (piedras hasta 10 por celda); USAR un cartucho suma 6 piedras a la reserva del jugador; las mejoras de la honda (liga: recarga 0,8→0,5 s y disparo más rápido; horquilla: las piedras tumban ratas de un golpe) se aplican al recogerlas y deben sobrevivir a la muerte (persisten en el bucle) y al guardado (user://fobia_save.json con versión, salud, piedras, batería, mejoras, conocimiento, vagón y posición). Casos a cazar: apilar sobre el máximo, usar un objeto sin celdas libres, guardar a mitad de apagón/parada/muerte, cargar una partida de otra versión, la reserva de piedras que se desborda o queda negativa, mejoras aplicadas dos veces, el guardado que no se escribe si el juego se cierra en el menú, etc. Para cada hallazgo: archivo/función, mecanismo exacto y prueba mínima. Responde en español, técnico, sin rodeos. CÓDIGO:

===== scripts/maletin.gd =====
extends CanvasLayer
## EL MALETÍN de FOBIA (orden de Darrin: como el de Resident Evil 4):
## retícula 8×5 donde se GUARDAN y ORDENAN todas las cosas. Tocas un
## objeto para elegirlo, tocas una celda libre para moverlo, y con USAR
## consumes lo usable (vendaje, pila, cartucho). Abrirlo pausa el mundo.

const CELDA := 66
const COLS := 8
const FILAS := 5

var juego: Node
var _panel: PanelContainer
var _rejilla: Control
var _botones: Array = []
var _seleccion := -1
var _btn_usar: Button
var _info: Label

const COLORES := {
	"piedra": Color(0.45, 0.43, 0.40),
	"cartucho": Color(0.55, 0.30, 0.14),
	"vendaje": Color(0.75, 0.72, 0.66),
	"pila": Color(0.25, 0.45, 0.60),
	"liga": Color(0.60, 0.16, 0.14),
	"horquilla": Color(0.40, 0.42, 0.48),
}
const NOMBRES := {
	"piedra": "PIEDRA", "cartucho": "CARTUCHO", "vendaje": "VENDAJE",
	"pila": "PILA", "liga": "LIGA+", "horquilla": "HORQUILLA",
}
const DESCRIPCIONES := {
	"piedra": "Piedra de río. Munición de la resortera.",
	"cartucho": "Cartucho de piedras. USAR: +6 piedras.",
	"vendaje": "Vendaje sucio pero útil. USAR: +50 de vida.",
	"pila": "Pila gastada. USAR: +40 de luz del móvil.",
	"liga": "Liga reforzada. Tiro más rápido, recarga breve.",
	"horquilla": "Horquilla de acero. La piedra derriba ratas.",
}

func construir() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.anchor_left = 0.5; _panel.anchor_right = 0.5
	_panel.anchor_top = 0.5; _panel.anchor_bottom = 0.5
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.07, 0.055, 0.04, 0.97)
	est.corner_radius_top_left = 10; est.corner_radius_top_right = 10
	est.corner_radius_bottom_left = 10; est.corner_radius_bottom_right = 10
	est.border_width_left = 4; est.border_width_top = 4
	est.border_width_right = 4; est.border_width_bottom = 4
	est.border_color = Color(0.35, 0.26, 0.16, 1)
	est.content_margin_left = 22; est.content_margin_right = 22
	est.content_margin_top = 16; est.content_margin_bottom = 16
	_panel.add_theme_stylebox_override("panel", est)
	add_child(_panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 10)
	_panel.add_child(caja)
	var titulo := Label.new()
	titulo.text = "MALETÍN"
	titulo.add_theme_font_size_override("font_size", 28)
	titulo.add_theme_color_override("font_color", Color(0.9, 0.8, 0.6))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(titulo)
	_rejilla = Control.new()
	_rejilla.custom_minimum_size = Vector2(COLS * CELDA, FILAS * CELDA)
	_rejilla.mouse_filter = Control.MOUSE_FILTER_STOP
	_rejilla.gui_input.connect(_al_tocar_rejilla)
	caja.add_child(_rejilla)
	var fondo := Control.new()
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.draw.connect(_dibujar_rejilla.bind(fondo))
	_rejilla.add_child(fondo)
	fondo.move_to_front()
	fondo.queue_redraw()
	_info = Label.new()
	_info.text = "Toca un objeto para elegirlo; toca una celda para moverlo."
	_info.add_theme_font_size_override("font_size", 17)
	_info.add_theme_color_override("font_color", Color(0.85, 0.82, 0.75))
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(_info)
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 14)
	caja.add_child(fila)
	_btn_usar = _boton_m("USAR")
	_btn_usar.pressed.connect(func() -> void:
		if _seleccion >= 0:
			juego.usar_item(_seleccion))
	fila.add_child(_btn_usar)
	var bc := _boton_m("CERRAR")
	bc.pressed.connect(func() -> void: juego.ui_maletin())
	fila.add_child(bc)
	visible = false

func _boton_m(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(170, 50)
	b.add_theme_font_size_override("font_size", 22)
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.10, 0.14, 0.26, 0.9)
	est.corner_radius_top_left = 12; est.corner_radius_top_right = 12
	est.corner_radius_bottom_left = 12; est.corner_radius_bottom_right = 12
	est.border_width_left = 2; est.border_width_top = 2
	est.border_width_right = 2; est.border_width_bottom = 2
	est.border_color = Color(1.0, 0.85, 0.55, 0.55)
	b.add_theme_stylebox_override("normal", est)
	return b

func _dibujar_rejilla(fondo: Control) -> void:
	for x in range(COLS):
		for y in range(FILAS):
			var r := Rect2(x * CELDA + 2, y * CELDA + 2, CELDA - 4, CELDA - 4)
			fondo.draw_rect(r, Color(0.16, 0.13, 0.10, 0.9))
			fondo.draw_rect(r, Color(0.4, 0.32, 0.2, 0.5), false, 1.5)

func abrir() -> void:
	visible = true
	_seleccion = -1
	refrescar()

func cerrar() -> void:
	visible = false
	_seleccion = -1

func refrescar() -> void:
	for b in _botones:
		(b as Node).queue_free()
	_botones.clear()
	var inv: Array = juego.inventario
	for i in range(inv.size()):
		var it: Dictionary = inv[i]
		var b := Button.new()
		b.text = NOMBRES.get(it["tipo"], "?") + ("\n×%d" % int(it["cant"]) if int(it.get("cant", 1)) > 1 else "")
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 15)
		b.position = Vector2(int(it["x"]) * CELDA + 3, int(it["y"]) * CELDA + 3)
		b.size = Vector2(int(it["w"]) * CELDA - 6, int(it["h"]) * CELDA - 6)
		b.process_mode = Node.PROCESS_MODE_ALWAYS
		var est := StyleBoxFlat.new()
		var c: Color = COLORES.get(it["tipo"], Color.GRAY)
		est.bg_color = c.darkened(0.25) if i == _seleccion else c
		est.corner_radius_top_left = 8; est.corner_radius_top_right = 8
		est.corner_radius_bottom_left = 8; est.corner_radius_bottom_right = 8
		est.border_width_left = 3 if i == _seleccion else 1
		est.border_width_top = 3 if i == _seleccion else 1
		est.border_width_right = 3 if i == _seleccion else 1
		est.border_width_bottom = 3 if i == _seleccion else 1
		est.border_color = Color(1.0, 0.85, 0.4) if i == _seleccion else Color(0, 0, 0, 0.6)
		b.add_theme_stylebox_override("normal", est)
		var idx := i
		b.pressed.connect(func() -> void: _elegir(idx))
		_rejilla.add_child(b)
		_botones.append(b)
	_btn_usar.disabled = _seleccion < 0

func _elegir(i: int) -> void:
	_seleccion = i
	var it: Dictionary = juego.inventario[i]
	_info.text = DESCRIPCIONES.get(it["tipo"], "")
	refrescar()

func _al_tocar_rejilla(evento: InputEvent) -> void:
	var pos: Vector2
	if evento is InputEventScreenTouch and (evento as InputEventScreenTouch).pressed:
		pos = (evento as InputEventScreenTouch).position
	elif evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed:
		pos = (evento as InputEventMouseButton).position
	else:
		return
	if _seleccion < 0:
		return
	var cx := int(pos.x / CELDA)
	var cy := int(pos.y / CELDA)
	if juego.mover_item(_seleccion, cx, cy):
		_info.text = "Objeto ordenado."
		refrescar()

## Para el autotest: el botón de un objeto por su tipo.
func boton_de_tipo(tipo: String) -> Button:
	var inv: Array = juego.inventario
	for i in range(inv.size()):
		if inv[i]["tipo"] == tipo:
			return _botones[i] as Button
	return null

func celda_global(cx: int, cy: int) -> Vector2:
	var r := _rejilla.get_global_rect()
	return r.position + Vector2(cx * CELDA + CELDA / 2, cy * CELDA + CELDA / 2)

func indice_seleccion() -> int:
	return _seleccion

===== scripts/juego.gd (guardado, mejoras, inventario) =====
