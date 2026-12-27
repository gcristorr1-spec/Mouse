extends Node
## INTRO DE FOBIA para --write-movie: arranque real del juego — el logo
## se forma en humo negro, las garras rayan la pantalla y el menú
## aparece sobre el vagón. Sin tocar nada: la secuencia tal cual.

func _ready() -> void:
	await get_tree().create_timer(0.3).timeout
	var escena: PackedScene = load("res://escenas/juego.tscn")
	var juego = escena.instantiate()
	add_child(juego)
	# logo completo (~5 s) + menú vivo unos segundos
	await get_tree().create_timer(10.5).timeout
	get_tree().quit(0)
