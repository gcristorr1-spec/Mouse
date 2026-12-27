class_name CalidadFobia
extends RefCounted
## Calidad REAL en tres niveles (patrón de la casa, orden de Darrin):
## BAJA · FLUIDA · ALTA, elegibles en OPCIONES y en PAUSA, con
## autodetección por GPU. Cada nivel cambia carga MEDIBLE: escala de
## render, MSAA, alcance de las luces y los 6 efectos de
## scripts/efectos.gd (geometría procedural extra, PBR, niebla/
## dispersión, nubes, partículas GPU y desenfoque de movimiento).
## El suelo de la casa es el Tecno Spark Go 2023 (Helio A22,
## PowerVR GE8300) → BAJA: ahí el motion blur y las normales PBR van
## apagados y nubes/partículas/geometría extra van reducidas, pero el
## contenido (tren, estación, colisiones) nunca se toca.

const NIVELES := ["BAJA", "FLUIDA", "ALTA"]

const PERFILES := {
	"BAJA": {"escala": 0.55, "particulas": 0.35, "msaa": 0, "luz_rango": 4.5,
		"geo": 0.45, "pbr": 0.0, "niebla": 0.5, "nubes": 0.25,
		"haces": 0.35, "motion_blur": 0.0},
	"FLUIDA": {"escala": 0.7, "particulas": 0.6, "msaa": 1, "luz_rango": 6.0,
		"geo": 0.75, "pbr": 0.7, "niebla": 0.8, "nubes": 0.6,
		"haces": 0.7, "motion_blur": 0.55},
	"ALTA": {"escala": 1.0, "particulas": 1.0, "msaa": 2, "luz_rango": 7.5,
		"geo": 1.0, "pbr": 1.0, "niebla": 1.0, "nubes": 1.0,
		"haces": 1.0, "motion_blur": 1.0},
}

static func siguiente(actual: String) -> String:
	var i := NIVELES.find(actual)
	return NIVELES[(i + 1) % NIVELES.size()]

static func perfil(nombre: String) -> Dictionary:
	return PERFILES.get(nombre, PERFILES["FLUIDA"])

static func detectar() -> String:
	var gpu := RenderingServer.get_video_adapter_name().to_lower()
	if gpu == "":
		return "FLUIDA"
	# suelo de la casa: Tecno Spark Go 2023 = Helio A22 + PowerVR GE8300
	for marca in ["powervr", "ge8320", "ge8300", "ge8100", "mali-400", "mali-450", "mali-t6", "mali-t7", "mali-t8", "adreno (tm) 3", "adreno (tm) 4", "adreno (tm) 50", "adreno (tm) 51"]:
		if gpu.contains(marca):
			return "BAJA"
	# gama baja-media conocida (Redmi 14C de Darrin: Helio G81, Mali-G52):
	# FLUIDA de entrada, la red FPS baja efectos si el teléfono no da
	for marca in ["mali-g52", "mali-g57", "mali-g51", "mali-g31"]:
		if gpu.contains(marca):
			return "FLUIDA"
	for marca in ["adreno (tm) 7", "adreno (tm) 8", "mali-g77", "mali-g78", "mali-g79", "mali-g710", "mali-g9", "apple", "rtx", "gtx", "radeon rx", "iris xe"]:
		if gpu.contains(marca):
			return "ALTA"
	return "FLUIDA"

## Aplica el perfil al viewport raíz. Devuelve la escala aplicada.
static func aplicar(nombre: String) -> float:
	var p := perfil(nombre)
	var vp := Engine.get_main_loop().root as Viewport
	vp.scaling_3d_scale = float(p["escala"])
	vp.msaa_3d = int(p["msaa"]) as Viewport.MSAA
	return float(p["escala"])
