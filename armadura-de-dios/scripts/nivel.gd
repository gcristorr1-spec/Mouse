extends Node2D

const TILE := 16
const VERSOS := {
	"escudo": "«Sobre todo, tomad el escudo de la fe, con que podáis apagar todos los dardos de fuego del maligno.» — Efesios 6:16",
	"coraza": "«Estad, pues, firmes, ceñidos vuestros lomos con la verdad, y vestidos con la coraza de justicia,» — Efesios 6:14",
	"yelmo": "«Y tomad el yelmo de la salvación, y la espada del Espíritu, que es la palabra de Dios;» — Efesios 6:17",
	"cinturon": "«Estad, pues, firmes, ceñidos vuestros lomos con la verdad...» — Efesios 6:14",
	"calzado": "«y calzados los pies con el apresto del evangelio de la paz.» — Efesios 6:15",
	"victoria": "«Por tanto, tomad toda la armadura de Dios, para que podáis resistir en el día malo, y habiendo acabado todo, estar firmes.» — Efesios 6:13"
}
const NOMBRES_MUNDO := {1: "Bosque", 2: "Ruinas del castillo", 3: "Montaña de fuego"}
const TILE_NOMBRE := {1: "bosque", 2: "ruinas", 3: "fuego"}

var mundo: int = 1
var jugador: Jugador
var camara: Camera2D
var ancho_px: float = 0.0
var dragon: Dragon
var arena_x: float = 0.0
var arena_activada: bool = false
var muro_arena: StaticBody2D
var portal: Area2D
var portal_activo: bool = false
var terminado: bool = false

var hud_corazones: HBoxContainer
var hud_monedas_label: Label
var hud_piezas: HBoxContainer
var capa_hud: CanvasLayer
var capa_overlay: CanvasLayer
var lbl_mensaje: Label
var pos_segura: Vector2 = Vector2(56, 200)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mundo = Juego.mundo_actual
	_construir()

func _generar_filas() -> Array:
	# Genera filas de texto: 17 filas. Suelo filas 15-16.
	var W := 230
	var filas: Array = []
	for r in 17:
		var s := ""
		for c in W:
			s += " "
		filas.append(s)
	var poner = func(r: int, c: int, ch: String):
		var s: String = filas[r]
		s = s.substr(0, c) + ch + s.substr(c + 1)
		filas[r] = s
	for c in W:
		poner.call(15, c, "#")
		poner.call(16, c, "#")
	# huecos en el suelo (saltables, 3 tiles) lejos de inicio y arena
	for hueco in [40, 95, 150]:
		for k in 3:
			poner.call(15, hueco + k, " ")
	# plataformas y monedas
	var plataformas := [[10, 12], [22, 11], [34, 12], [52, 11], [64, 12], [78, 11], [88, 12], [108, 11], [120, 12], [134, 11], [146, 12], [162, 11], [174, 12]]
	for p in plataformas:
		for k in 4:
			poner.call(p[1], p[0] + k, "=")
			poner.call(p[1] - 1, p[0] + k, "C")
	# monedas en el suelo
	for c in [18, 30, 46, 58, 72, 84, 100, 114, 128, 140, 156, 168, 182]:
		poner.call(14, c, "C")
	# corazón extra
	poner.call(10, 66, "V")
	# enemigos
	var enemigos := [[26, "E"], [48, "D"], [70, "E"], [92, "D"], [112, "E"], [126, "D"], [144, "E"], [160, "D"], [176, "E"]]
	for e in enemigos:
		poner.call(14, e[0], e[1])
	poner.call(8, 56, "M")
	poner.call(8, 104, "M")
	poner.call(8, 152, "M")
	# jugador y salida
	poner.call(14, 3, "P")
	poner.call(14, W - 4, "S")
	# zona dragón: B marca el centro de la arena (últimos ~34 tiles)
	poner.call(6, W - 20, "B")
	return filas

func _construir() -> void:
	var filas := _generar_filas()
	var H := filas.size()
	var W := (filas[0] as String).length()
	ancho_px = W * TILE
	# Fondos parallax
	var tn: String = TILE_NOMBRE[mundo]
	var capa_lejos := ParallaxBackground.new()
	var pl := ParallaxLayer.new()
	pl.motion_scale = Vector2(0.3, 0.0)
	pl.motion_mirroring = Vector2(480, 0)
	var bg1 := Sprite2D.new()
	bg1.texture = Util.tex("res://sprites/bg_%s_lejos.png" % tn, 480, 270, Color(0.15, 0.25, 0.4))
	bg1.centered = false
	bg1.position = Vector2(0, -30)
	pl.add_child(bg1)
	capa_lejos.add_child(pl)
	add_child(capa_lejos)
	var capa_cerca := ParallaxBackground.new()
	var pc := ParallaxLayer.new()
	pc.motion_scale = Vector2(0.6, 0.0)
	pc.motion_mirroring = Vector2(480, 0)
	var bg2 := Sprite2D.new()
	bg2.texture = Util.tex("res://sprites/bg_%s_cerca.png" % tn, 480, 270, Color(0, 0, 0, 0))
	bg2.centered = false
	bg2.position = Vector2(0, -30)
	pc.add_child(bg2)
	capa_cerca.add_child(pc)
	add_child(capa_cerca)
	# Tiles
	var tex_tile := Util.tex("res://sprites/tile_%s.png" % tn, 48, 16, Color(0.4, 0.3, 0.2))
	var tiles_tex: Array = []
	for i in 3:
		var at := AtlasTexture.new()
		at.atlas = tex_tile
		at.region = Rect2(i * 16, 0, 16, 16)
		tiles_tex.append(at)
	var contenedor := Node2D.new()
	add_child(contenedor)
	for r in H:
		var fila: String = filas[r]
		var c := 0
		while c < W:
			var ch := fila[c]
			if ch == "#" or ch == "=":
				var inicio := c
				while c < W and fila[c] == ch:
					c += 1
				var largo := c - inicio
				for k in largo:
					var sp := Sprite2D.new()
					sp.texture = tiles_tex[0 if (ch == "#" and r == 15) else (1 if ch == "#" else 2)]
					sp.centered = false
					sp.position = Vector2((inicio + k) * TILE, r * TILE)
					contenedor.add_child(sp)
				var cuerpo := StaticBody2D.new()
				var col := CollisionShape2D.new()
				var rect := RectangleShape2D.new()
				rect.size = Vector2(largo * TILE, TILE)
				col.shape = rect
				col.position = Vector2((inicio + largo / 2.0) * TILE, r * TILE + 8)
				cuerpo.add_child(col)
				if ch == "=":
					col.one_way_collision = true
				add_child(cuerpo)
			else:
				c += 1
	# Entidades
	for r in H:
		var fila: String = filas[r]
		for c in W:
			var ch := fila[c]
			var pos := Vector2(c * TILE + 8, (r + 1) * TILE)
			match ch:
				"P":
					jugador = Jugador.new()
					jugador.position = pos
					jugador.nivel = self
					add_child(jugador)
				"C":
					_crear_moneda(pos)
				"V":
					_crear_corazon(pos)
				"E", "D", "M":
					var tipo := "esqueleto" if ch == "E" else ("duende" if ch == "D" else "murcielago")
					var en = Enemigo.new()
					en.configurar(tipo, (c - 6) * TILE, (c + 6) * TILE)
					en.position = pos
					add_child(en)
				"S":
					_crear_portal(pos)
				"B":
					arena_x = (c - 14) * TILE
					dragon = Dragon.new()
					dragon.mundo = mundo
					dragon.position = Vector2(c * TILE, 234)
					dragon.nivel = self
					add_child(dragon)
					dragon.derrotado.connect(_on_dragon_derrotado)
	# Cámara
	camara = Camera2D.new()
	camara.position_smoothing_enabled = true
	camara.limit_left = 0
	camara.limit_right = int(ancho_px)
	camara.limit_top = -60
	camara.limit_bottom = 272
	jugador.add_child(camara)
	camara.make_current()
	# Muro de arena (invisible hasta activarse)
	muro_arena = StaticBody2D.new()
	var mcol := CollisionShape2D.new()
	var mrect := RectangleShape2D.new()
	mrect.size = Vector2(8, 200)
	mcol.shape = mrect
	mcol.position = Vector2(arena_x, 170)
	muro_arena.add_child(mcol)
	mcol.disabled = true
	muro_arena.set_meta("col", mcol)
	add_child(muro_arena)
	_construir_hud()
	actualizar_hud()

func _crear_moneda(pos: Vector2) -> void:
	var a := Area2D.new()
	a.position = pos - Vector2(0, 8)
	var sp := AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.add_animation("giro")
	sf.set_animation_speed("giro", 6.0)
	for fr in Util.frames_from_strip("res://sprites/coin.png", 12, 12, 2, Color(1, 0.85, 0.2)):
		sf.add_frame("giro", fr)
	sp.sprite_frames = sf
	sp.play("giro")
	a.add_child(sp)
	var col := CollisionShape2D.new()
	var ci := CircleShape2D.new()
	ci.radius = 8.0
	col.shape = ci
	a.add_child(col)
	a.body_entered.connect(func(b):
		if b.is_in_group("jugador"):
			Juego.monedas += 1
			Util.play(self, "res://audio/coin.wav", -10.0)
			actualizar_hud()
			a.queue_free())
	add_child(a)

func _crear_corazon(pos: Vector2) -> void:
	var a := Area2D.new()
	a.position = pos - Vector2(0, 8)
	var sp := Sprite2D.new()
	sp.texture = Util.tex("res://sprites/heart.png", 14, 14, Color(1, 0.2, 0.3))
	a.add_child(sp)
	var col := CollisionShape2D.new()
	var ci := CircleShape2D.new()
	ci.radius = 9.0
	col.shape = ci
	a.add_child(col)
	a.body_entered.connect(func(b):
		if b.is_in_group("jugador") and b.corazones < Juego.corazones_max:
			b.corazones += 1
			actualizar_hud()
			a.queue_free())
	add_child(a)

func _crear_portal(pos: Vector2) -> void:
	portal = Area2D.new()
	portal.position = pos - Vector2(0, 16)
	var sp := Sprite2D.new()
	sp.texture = Util.tex("res://sprites/fireball.png", 16, 16, Color(0.4, 0.8, 1))
	sp.scale = Vector2(2, 4)
	sp.modulate = Color(0.5, 0.9, 1, 0.7)
	portal.add_child(sp)
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(28, 60)
	col.shape = rect
	portal.add_child(col)
	portal.body_entered.connect(func(b):
		if b.is_in_group("jugador") and portal_activo and not terminado:
			terminado = true
			_siguiente())
	add_child(portal)

func _process(_delta: float) -> void:
	if get_tree().paused:
		return
	if jugador == null or terminado:
		return
	if not arena_activada and dragon != null and jugador.global_position.x >= arena_x:
		arena_activada = true
		(muro_arena.get_meta("col") as CollisionShape2D).disabled = false
		dragon.activar()
		_mostrar_mensaje("¡El dragón del Mundo %d!" % mundo)
	if jugador.is_on_floor():
		pos_segura = jugador.global_position
	if jugador.global_position.y > 340:
		jugador.global_position = pos_segura + Vector2(0, -4)
		jugador.velocity = Vector2.ZERO
		jugador.invulnerable = 0.0
		jugador.recibir_dano(jugador.global_position + Vector2(16, 0))

func _mostrar_mensaje(txt: String) -> void:
	lbl_mensaje.text = txt
	lbl_mensaje.visible = true
	var tw := create_tween()
	tw.tween_interval(2.0)
	tw.tween_callback(func(): lbl_mensaje.visible = false)

# ---------- HUD ----------
func _construir_hud() -> void:
	capa_hud = CanvasLayer.new()
	add_child(capa_hud)
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_hud.add_child(raiz)
	hud_corazones = HBoxContainer.new()
	hud_corazones.position = Vector2(8, 6)
	raiz.add_child(hud_corazones)
	var coin_icon := TextureRect.new()
	coin_icon.texture = Util.tex("res://sprites/coin.png", 12, 12, Color(1, 0.85, 0.2))
	coin_icon.custom_minimum_size = Vector2(14, 14)
	coin_icon.position = Vector2(8, 26)
	raiz.add_child(coin_icon)
	hud_monedas_label = Label.new()
	hud_monedas_label.position = Vector2(26, 24)
	hud_monedas_label.add_theme_font_size_override("font_size", 14)
	raiz.add_child(hud_monedas_label)
	hud_piezas = HBoxContainer.new()
	hud_piezas.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hud_piezas.position = Vector2(-75, 6)
	raiz.add_child(hud_piezas)
	lbl_mensaje = Label.new()
	lbl_mensaje.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lbl_mensaje.position = Vector2(-150, 40)
	lbl_mensaje.custom_minimum_size = Vector2(300, 24)
	lbl_mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_mensaje.add_theme_font_size_override("font_size", 16)
	lbl_mensaje.visible = false
	raiz.add_child(lbl_mensaje)
	# Botón pausa táctil
	var btn_pausa := Button.new()
	btn_pausa.text = "II"
	btn_pausa.custom_minimum_size = Vector2(40, 40)
	btn_pausa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn_pausa.position = Vector2(-48, 6)
	btn_pausa.pressed.connect(_toggle_pausa)
	raiz.add_child(btn_pausa)
	# Controles táctiles
	if OS.has_feature("web_android") or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or "capturas" in OS.get_cmdline_user_args() or "capturas" in OS.get_cmdline_args():
		_crear_controles_tactiles(raiz)
	# Capa de overlays
	capa_overlay = CanvasLayer.new()
	capa_overlay.layer = 10
	add_child(capa_overlay)

func _crear_controles_tactiles(raiz: Control) -> void:
	var hacer = func(txt: String, pos: Vector2, ancla: int, accion: String) -> Button:
		var b := Button.new()
		b.text = txt
		b.add_theme_font_size_override("font_size", 11)
		b.custom_minimum_size = Vector2(66, 56)
		b.set_anchors_preset(ancla)
		b.position = pos
		b.modulate.a = 0.75
		b.button_down.connect(func(): Input.action_press(accion))
		b.button_up.connect(func(): Input.action_release(accion))
		raiz.add_child(b)
		return b
	hacer.call("◀", Vector2(10, -66), Control.PRESET_BOTTOM_LEFT, "izquierda")
	hacer.call("▶", Vector2(76, -66), Control.PRESET_BOTTOM_LEFT, "derecha")
	hacer.call("ESCUDO", Vector2(-212, -66), Control.PRESET_BOTTOM_RIGHT, "bloquear")
	hacer.call("ESPADA", Vector2(-142, -66), Control.PRESET_BOTTOM_RIGHT, "atacar")
	hacer.call("SALTAR", Vector2(-72, -66), Control.PRESET_BOTTOM_RIGHT, "saltar")

func actualizar_hud() -> void:
	if hud_corazones == null:
		return
	for h in hud_corazones.get_children():
		h.queue_free()
	for i in Juego.corazones_max:
		var tr := TextureRect.new()
		tr.texture = Util.tex("res://sprites/heart.png" if (jugador and i < jugador.corazones) else "res://sprites/heart_empty.png", 14, 14, Color(1, 0.2, 0.3) if i < (jugador.corazones if jugador else 0) else Color(0.3, 0.3, 0.3))
		tr.custom_minimum_size = Vector2(16, 16)
		hud_corazones.add_child(tr)
	hud_monedas_label.text = "x %d" % Juego.monedas
	for p in hud_piezas.get_children():
		p.queue_free()
	var orden := ["cinturon", "coraza", "calzado", "escudo", "yelmo", "espada"]
	for pieza in orden:
		var tr := TextureRect.new()
		tr.texture = Util.tex("res://sprites/icon_%s.png" % pieza, 24, 24, Color(0.9, 0.8, 0.4))
		tr.custom_minimum_size = Vector2(24, 24)
		var ganada: bool = true if pieza == "espada" else bool(Juego.piezas.get(pieza, false))
		tr.modulate = Color(1, 1, 1, 1) if ganada else Color(0.4, 0.4, 0.4, 0.45)
		hud_piezas.add_child(tr)

# ---------- Pausa ----------
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		_toggle_pausa()

func _toggle_pausa() -> void:
	Util.play(self, "res://audio/click.wav", -10.0)
	if get_tree().paused:
		get_tree().paused = false
		for n in capa_overlay.get_children():
			n.queue_free()
	else:
		get_tree().paused = true
		_mostrar_pausa()

func _mostrar_pausa() -> void:
	var panel := _panel_base("PAUSA")
	var v := panel.get_meta("vbox") as VBoxContainer
	_agregar_boton(v, "Continuar", _toggle_pausa)
	_agregar_boton(v, "Reiniciar nivel", func():
		get_tree().paused = false
		get_tree().reload_current_scene())
	_agregar_boton(v, "Guardar", func():
		Juego.guardar()
		_mostrar_mensaje_overlay(panel, "Partida guardada"))
	_agregar_boton(v, "Salir al menú", func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://menu.tscn"))

func _panel_base(titulo: String) -> PanelContainer:
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.65)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.process_mode = Node.PROCESS_MODE_ALWAYS
	capa_overlay.add_child(fondo)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(320, 0)
	panel.position = Vector2(-160, -110)
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	fondo.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var lbl := Label.new()
	lbl.text = titulo
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 22)
	v.add_child(lbl)
	panel.set_meta("vbox", v)
	panel.set_meta("fondo", fondo)
	return panel

func _agregar_boton(v: VBoxContainer, txt: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	b.pressed.connect(func():
		Util.play(self, "res://audio/click.wav", -10.0)
		accion.call())
	v.add_child(b)
	return b

func _agregar_texto(v: VBoxContainer, txt: String, tam: int = 14) -> Label:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(300, 0)
	l.add_theme_font_size_override("font_size", tam)
	v.add_child(l)
	return l

func _mostrar_mensaje_overlay(panel: PanelContainer, txt: String) -> void:
	var v := panel.get_meta("vbox") as VBoxContainer
	_agregar_texto(v, txt, 13)

func _limpiar_overlay() -> void:
	for n in capa_overlay.get_children():
		n.queue_free()

# ---------- Flujo de mundo ----------
func _on_dragon_derrotado() -> void:
	get_tree().paused = true
	var piezas_mundo: Array = []
	if mundo == 1:
		Juego.piezas["escudo"] = true
		piezas_mundo = [["Escudo de la fe", VERSOS["escudo"]]]
	elif mundo == 2:
		Juego.piezas["coraza"] = true
		Juego.piezas["yelmo"] = true
		piezas_mundo = [["Coraza de justicia", VERSOS["coraza"]], ["Yelmo de la salvación", VERSOS["yelmo"]]]
	else:
		Juego.piezas["cinturon"] = true
		Juego.piezas["calzado"] = true
		piezas_mundo = [["Cinturón de la verdad", VERSOS["cinturon"]], ["Calzado del evangelio de la paz", VERSOS["calzado"]]]
	Juego.recalcular()
	if jugador:
		jugador.corazones = Juego.corazones_max
		jugador.actualizar_set()
	Juego.mundo_desbloqueado = maxi(Juego.mundo_desbloqueado, mini(mundo + 1, 3))
	Juego.guardar()
	actualizar_hud()
	if mundo == 3:
		_mostrar_victoria()
		return
	var tit := "¡Pieza de la armadura!"
	var panel := _panel_base(tit)
	var v := panel.get_meta("vbox") as VBoxContainer
	for p in piezas_mundo:
		_agregar_texto(v, "★ " + p[0], 18)
		_agregar_texto(v, p[1], 13)
	_agregar_boton(v, "Continuar", func():
		get_tree().paused = false
		_limpiar_overlay()
		portal_activo = true
		_mostrar_mensaje("¡El portal está abierto! Avanza →"))

func _mostrar_victoria() -> void:
	var panel := _panel_base("¡VICTORIA!")
	var v := panel.get_meta("vbox") as VBoxContainer
	_agregar_texto(v, VERSOS["victoria"], 14)
	_agregar_texto(v, "¡Has vencido! Estad firmes.", 18)
	_agregar_boton(v, "Menú", func():
		get_tree().paused = false
		_limpiar_overlay()
		get_tree().change_scene_to_file("res://menu.tscn"))

func _siguiente() -> void:
	if mundo < 3:
		Juego.mundo_actual = mundo + 1
		get_tree().change_scene_to_file("res://nivel.tscn")
	else:
		get_tree().change_scene_to_file("res://menu.tscn")

func game_over() -> void:
	get_tree().paused = true
	var panel := _panel_base("FIN DEL JUEGO")
	var v := panel.get_meta("vbox") as VBoxContainer
	_agregar_texto(v, "«Estad firmes...» Inténtalo de nuevo, valiente.", 13)
	_agregar_boton(v, "Reintentar", func():
		get_tree().paused = false
		get_tree().reload_current_scene())
	_agregar_boton(v, "Menú", func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://menu.tscn"))
