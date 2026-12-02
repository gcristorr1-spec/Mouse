# PERSONAJES — «EMMANUEL — AVENTURA MILAGROSA» — Fase A (activos)

Pasada de personajes con MPFB/MakeHuman dentro de Blender, conocimiento de Bezalel.
Fecha: 2026-12-01 (noche). **Solo se crearon los activos; nada se integró al juego**
(no se tocaron `main.gd`, escenas, `project.godot` ni `PRODUCCION.md`).

## MPFB: instaló y funcionó ✅

- **MPFB 2.0.18** (MakeHuman Plugin for Blender), gratuito, activos CC0.
- Instalación: clon del repo oficial `makehumancommunity/mpfb2` (tag `v2.0.18`),
  empaquetado como extensión y instalado con
  `blender --command extension install-file -r user_default`.
  Quedó en `~/.config/blender/5.3/extensions/user_default/mpfb/`.
- Paquete de activos del sistema **makehuman_system_assets (CC0, 280 MB)** descargado de
  `files2.makehumancommunity.org` y extraído en el directorio de datos de usuario de MPFB
  (`~/.config/blender/5.3/extensions/.user/user_default/mpfb/data/`):
  pieles, pelo, ojos, cejas, dientes, lengua.
- **Verificación headless superada**: script `scripts/test_mpfb.py` creó un humano base
  (19 158 vértices), le aplicó el rig `game_engine` (53 huesos) y exportó sin errores.
- Todo el pipeline es por scripts `bpy` en modo `--background` (ver `scripts/`).

## Cómo se construyó cada personaje

1. Humano MPFB con parámetros macro de la región (mezcla caucásica/africana, piel
   teñida a moreno con nodo multiplicador sobre la textura de piel CC0).
2. Rig **`game_engine`** de MPFB (53 huesos, pensado para motores de juego).
3. Ojos low-poly, cejas, dientes y lengua del paquete CC0.
4. Pelo del paquete CC0 (`long01` / `short01`, material GAMEENGINE con tinte;
   el pelo canoso usa material liso gris porque el tinte sobre las hebras no aclaraba).
5. **Barba y bigote modelados por geometría** (elipsoide recortado ajustado a la
   mandíbula; la línea de la boca se toma de los dientes del personaje).
6. **Vestuario modelado por geometría real** (script `scripts/build_character.py`):
   - **Túnica** larga hasta los tobillos: torno (lathe) elíptico cuyo perfil se mide
     del cuerpo evaluado de cada personaje (cintura, pecho, cadera, rodilla).
   - **Manto**: cáscara parcial del mismo torno (radios = perfil de la túnica + 0,018)
     que cubre espalda y un costado, abierto al frente.
   - **Banda diagonal** del manto cruzando el pecho de un hombro a la cadera opuesta.
   - **Cinturón** (toro aplanado), **mangas cortas** (conos alineados al hueso del
     brazo), **sandalias** (suela + correa, ubicadas desde los huesos de los pies).
   - **Paño de cabeza** donde corresponde: cúpula recortada con abertura facial sobre
     la línea de las cejas + caída trasera (lathe parcial).
   - Materiales de tela: color liso con rugosidad alta y relieve procedural de ruido
     (sin texturas externas; las telas del paquete Megascans/ambientCG no encajaban
     como tela de época y el color liso se lee mejor a escala de juego).
7. **Pesos al esqueleto**: transferencia por vértice más cercano desde el cuerpo
   (solo grupos que son huesos del rig) + modificador Armature en cada prenda.
   (El modificador DataTransfer de Blender 5.3 no transfirió grupos en esta VM —
   verificado con `scripts/test_dt.py` — por eso la transferencia es propia.)
8. Exportación con el flujo de MPFB (`create_character_copy` +
   `bake_modifiers_remove_helpers`) a **glTF binario (.glb)**, con piel (skin) y
   53 articulaciones en cada archivo. Verificado re-importando cada GLB.

## Personajes exportados

| Archivo | Quién | Rasgos | Vestuario |
|---|---|---|---|
| `jesus.glb` (13,7 MB) | **Jesús** | Hombre joven-adulto, piel morena clara (tinte sobre piel caucásica joven), pelo largo oscuro `long01`, barba larga oscura modelada, expresión serena del sistema | Túnica crudo/lino (0.87, 0.82, 0.70), manto y banda **rojos** (como la V1), cinturón marrón, sandalias |
| `bartimeo.glb` (10,8 MB) | **Bartimeo** | Hombre mayor (edad 0.85), pelo corto y barba larga **canosos**, aspecto humilde, complexión ligera | Túnica tierra apagada oscura, manto marrón muy oscuro, cinturón sencillo, sandalias |
| `aldeano.glb` (13,1 MB) | **Aldeano** | Hombre adulto, pelo corto oscuro, barba corta oscura, más musculoso | Túnica marrón/ocre, manto y banda verde tierra, cinturón, sandalias |
| `aldeana.glb` (13,6 MB) | **Aldeana** | Mujer adulta, piel morena clara, pelo largo oscuro visible bajo el paño | Túnica tierra clara, manto y banda **azules**, **paño de cabeza azul** con caída trasera, cinturón, sandalias |
| `anciano.glb` (11,9 MB) | **Anciano** | Hombre muy mayor (edad 0.97), pelo corto y barba larga **canosos** | Túnica oscura, manto rojo apagado, **paño de cabeza** tierra, **bastón de madera** junto a la mano derecha (objeto separado, hijo del rig, sin pesos: la fase de integración puede emparentarlo al hueso `hand_r` o retirarlo), sandalias |

Fuentes editables: `fuentes/<nombre>.blend` (humano MPFB completo + prendas, antes de
la copia de exportación). Controles visuales: `controles/<nombre>.png` (render Cycles
del **GLB ya exportado**, re-importado en escena vacía: es exactamente lo que recibe el juego).

**Rostros genéricos del sistema MPFB en todos los casos: no imitan a ningún actor ni
a ninguna persona real.**

## Animaciones

- **Ningún GLB trae animación todavía.** Todos traen el esqueleto `game_engine`
  (53 huesos) con pesos completos en cuerpo y prendas, listos para animar en Godot.
- **Caminata de Mixamo → Jesús: NO quedó horneada** (tarea para la fase de integración).
  Se intentó un retarget propio por deltas de mundo (script `scripts/retarget_walk.py`,
  mapeo completo 22/22 huesos `mixamorig9:*` → rig `game_engine`); el resultado no pasó
  el control visual (fotogramas del ciclo idénticos al re-importar y deformación en la
  cara), así que se restauró el `jesus.glb` limpio. Vía recomendada para integración:
  retarget en Godot con **BoneMap + SkeletonProfileHumanoid** al importar el FBX de
  Mixamo (`~/workspace/equipo-blender-adobe/personajes/caminar-james.fbx`, huesos con
  prefijo `mixamorig9:`), o una herramienta de retarget (Rokoko/ExpyKit) en Blender.
  Tabla de equivalencias usada (Mixamo → game_engine): Hips→pelvis, Spine→spine_01,
  Spine1→spine_02, Spine2→spine_03, Neck→neck_01, Head→head, LeftShoulder→clavicle_l,
  LeftArm→upperarm_l, LeftForeArm→lowerarm_l, LeftHand→hand_l (ídem derecha),
  LeftUpLeg→thigh_l, LeftLeg→calf_l, LeftFoot→foot_l, LeftToeBase→ball_l (ídem derecha).

## Plan B (Mixamo James/Louise de época)

**No hizo falta**: MPFB funcionó. James y Louise quedan como elenco de refuerzo sin
vestir, en `~/workspace/equipo-blender-adobe/personajes/`, por si la integración los pide.

## Límites honestos

- **Pelo y barba aproximados**: el pelo usa los activos CC0 de MakeHuman (hebras con
  alfa en los oscuros; liso en los canosos). La barba es una masa elipsoidal recortada,
  no hebras: se lee como barba a distancia de juego, de cerca se nota geométrica.
- **Paño de cabeza estilizado**: cúpula recortada + caída; se lee como velo/manto de
  cabeza, con forma algo redondeada (sin simulación de tela ni pliegues reales).
- **La ropa no tiene simulación de tela**: es geometría rígida pesada al esqueleto
  (lathe/conos/cajas). Al caminar se moverá con los huesos; puede haber intersecciones
  menores en poses extremas, a revisar en la fase de integración con la animación puesta.
- **Expresiones**: las del sistema MPFB por defecto (neutras/serenas); no se modelaron
  expresiones faciales ni blendshapes de habla.
- **Escala**: alturas entre ~1,60 m (aldeana/anciano) y ~1,87 m (Jesús, el más alto,
  a propósito). Si integración quiere alturas más parejas, se ajusta en el `.blend`.
- Los GLB pesan 11–14 MB cada uno (texturas de piel 2K-4K incrustadas). Para Android
  conviene comprimir texturas en la importación de Godot (la fase de integración lo decide).
- En el visor de Blender, al re-importar un GLB aparece un objeto «Icosphere» vacío:
  es un artefacto del importador de Blender, **no** está dentro del archivo GLB
  (verificado leyendo los nodos del binario: 17–21 mallas, todas del personaje).
