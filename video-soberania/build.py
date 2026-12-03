#!/usr/bin/env python3
"""«SOBERANÍA» — muestra de motion graphics (30,0 s, 1080×1920, 30 fps).
Aplica motion-graphics-calidad (tiempos/curvas medidos, puertas G0-G5) y
motion-graphics-tecnicas (tipografía cinética, zonas seguras, retención)
sobre la base grabado. Sin karaoke, sin cama musical.
Escenas: S1 gancho 4,6 | S2 héroe 4,5 | S3 cinética 7,7 | S4 documento 6,6 | S5 cierre 6,6.
Chunks de render: render1 = 0-16,8 (S1-S3) · render2 = 16,8-30,0 (S4-S5)."""

FONTS = """
    @font-face { font-family: "Anton"; src: url("assets/fonts/Anton-Regular.ttf") format("truetype"); }
    @font-face { font-family: "SerifVerso"; src: url("assets/fonts/LiberationSerif-Regular.ttf") format("truetype"); }
    @font-face { font-family: "SerifVersoB"; src: url("assets/fonts/LiberationSerif-Bold.ttf") format("truetype"); }
    @font-face { font-family: "SerifVersoI"; src: url("assets/fonts/LiberationSerif-Italic.ttf") format("truetype"); }
"""

BASE_CSS = FONTS + """
    #root { position: absolute; inset: 0; background: #060302; overflow: hidden; }
    .cam { position: absolute; inset: -60px; }
    .bgimg { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
    .fgimg { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
    .trama { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; opacity: 0.13; }
    .vig { position: absolute; inset: 0; background: radial-gradient(ellipse at 50% 46%, rgba(0,0,0,0) 40%, rgba(3,1,0,0.52) 72%, rgba(0,0,0,0.94) 100%); }
    .pulse { position: absolute; inset: 0; background: radial-gradient(ellipse at 50% 40%, rgba(255,176,84,0.16) 0%, rgba(255,150,60,0) 62%); opacity: 0; }
    .scrim { position: absolute; inset: 0; background: linear-gradient(180deg, rgba(4,2,0,0.40) 0%, rgba(4,2,0,0) 26%, rgba(4,2,0,0) 60%, rgba(4,2,0,0.85) 100%); }
    .mask { overflow: hidden; display: block; }
    .maskin { display: block; will-change: transform; }
    .kw { color: #ffd97a; display: inline-block; will-change: transform; }
"""

def layers(p, dur, bgs, fgs=()):
    """bgs/fgs: lista de (id, src, start, dur) — capas de fondo con cortes duros."""
    h = f'    <div id="{p}-cam" class="cam">\n'
    for bid, src, st, du in bgs:
        h += f'      <div id="{p}-{bid}" class="clip" data-start="{st}" data-duration="{du}" data-track-index="0"><img class="bgimg" id="{p}-{bid}-img" src="{src}" alt=""/></div>\n'
    for fid, src, st, du in fgs:
        h += f'      <div id="{p}-{fid}" class="clip" data-start="{st}" data-duration="{du}" data-track-index="1"><img class="fgimg" id="{p}-{fid}-img" src="{src}" alt=""/></div>\n'
    h += '    </div>\n'
    h += f'    <div class="clip" data-start="0" data-duration="{dur}" data-track-index="2"><img class="trama" src="assets/halftone_lines.png" alt=""/></div>\n'
    h += f'    <div class="clip" data-start="0" data-duration="{dur}" data-track-index="3"><div class="pulse" id="{p}-pulse"></div></div>\n'
    h += f'    <div class="clip" data-start="0" data-duration="{dur}" data-track-index="4"><div class="vig"></div></div>\n'
    h += f'    <div class="clip" data-start="0" data-duration="{dur}" data-track-index="5"><div class="scrim"></div></div>\n'
    return h

def comp(cid, dur, css, body, js):
    return f"""<template>
  <style>{css}
  </style>
  <div id="root" data-composition-id="{cid}" data-width="1080" data-height="1920">
{body}  </div>
  <script>
    const tl = gsap.timeline({{ paused: true }});
{js}
    window.__timelines["{cid}"] = tl;
  </script>
</template>
"""

# ================= S1 · GANCHO (4,6 s) =================
s1_css = BASE_CSS + """
    .hook { position: absolute; z-index: 25; left: 90px; right: 90px; top: 560px; text-align: center; }
    .h1 { font-family: "Anton", sans-serif; font-size: 118px; letter-spacing: 2px; color: #f7ecd7; line-height: 1.08; text-shadow: 0 0 60px rgba(255,150,60,0.45), 0 8px 44px rgba(0,0,0,0.95); }
    .h2 { font-family: "Anton", sans-serif; font-size: 64px; letter-spacing: 3px; color: #f2e7cb; line-height: 1.15; margin-top: 34px; text-shadow: 0 6px 34px rgba(0,0,0,0.95); }
    .hrule { width: 300px; height: 4px; background: linear-gradient(90deg, rgba(217,164,65,0), #ffd97a, rgba(217,164,65,0)); margin: 36px auto 0; transform-origin: center; }
    .mask.h1 { overflow: visible; } /* la línea 1 nace a mitad de gesto SIN recorte: el fotograma 1 se lee completo (corrección Público 2) */
"""
s1_body = layers("a", 4.6, [("bg", "assets/img/bg_cielo.png", 0, 4.6)],
                 [("fg", "assets/img/fg_nubes.png", 0, 4.6)])
s1_body += """    <div id="a-hook" class="clip hook" data-start="0" data-duration="4.6" data-track-index="15">
      <span class="mask"><span class="maskin" id="a-h1">¿QUIÉN <span class="kw" id="a-manda">MANDA</span></span></span>
      <div class="hrule" id="a-rule"></div>
      <span class="mask"><span class="maskin h2" id="a-h2">EN EL CIELO… ¿Y EN LA TIERRA?</span></span>
    </div>
"""
# NOTA: .h1 se aplica al contenedor de la línea 1 vía clase en el span padre
s1_body = s1_body.replace('<span class="mask"><span class="maskin" id="a-h1">',
                          '<span class="mask h1"><span class="maskin" id="a-h1">')
s1_js = """
    // cámara: un solo grupo — empuje cruise + golpe de 1 f a 2,07 con cola softLand
    tl.fromTo("#a-cam", { scale: 1.07 }, { scale: 1.10, duration: 2.07, ease: "none" }, 0);
    tl.set("#a-cam", { scale: 1.175 }, 2.07);
    tl.to("#a-cam", { scale: 1.19, duration: 0.5, ease: "power3.out" }, 2.08);
    tl.to("#a-cam", { scale: 1.205, duration: 2.02, ease: "none" }, 2.58);
    // parallax: fondo deriva 10 px · nubes cercanas 24 px (razón 2,4x)
    tl.fromTo("#a-bg-img", { y: 0 }, { y: -10, duration: 4.6, ease: "none" }, 0);
    tl.fromTo("#a-fg-img", { y: 6, x: 0 }, { y: -18, x: -8, duration: 4.6, ease: "none" }, 0);
    // luz pulsante (vida en el cuadro)
    tl.fromTo("#a-pulse", { opacity: 0 }, { opacity: 0.55, duration: 2.3, ease: "sine.inOut", yoyo: true, repeat: 1 }, 0);
    // gancho EN PANTALLA desde el fotograma 1: la línea 1 nace a mitad de gesto (45%)
    tl.fromTo("#a-h1", { yPercent: 45 }, { yPercent: 0, duration: 0.233, ease: "power3.out" }, 0);
    // línea 2: desplazamiento 12 f + opacidad ayudante 5 f (nunca solo opacidad)
    tl.fromTo("#a-h2", { yPercent: 112, opacity: 0.3 }, { yPercent: 0, opacity: 1, duration: 0.4, ease: "power3.out" }, 0.3);
    tl.fromTo("#a-h2", { filter: "blur(5px)" }, { filter: "blur(0px)", duration: 0.233, ease: "power1.out" }, 0.3);
    // palabra clave MANDA salta sobre su sílaba tónica (0,4 s, quint-out)
    tl.fromTo("#a-manda", { y: 18 }, { y: 0, duration: 0.4, ease: "power4.out" }, 0.95);
    tl.fromTo("#a-rule", { scaleX: 0 }, { scaleX: 1, duration: 0.3, ease: "power3.out" }, 1.0);
    // salida accelExit (acelera), se solapa con la entrada de S2
    tl.to("#a-hook", { y: -70, opacity: 0, duration: 0.4, ease: "power2.in" }, 4.15);
"""

# ================= S2 · HÉROE SOBERANÍA (4,5 s) =================
s2_css = BASE_CSS + """
    .setup { position: absolute; z-index: 24; left: 90px; right: 90px; top: 400px; text-align: center; }
    .setup span { font-family: "Anton", sans-serif; font-size: 47px; letter-spacing: 4px; color: #f2e7cb; text-shadow: 0 4px 26px rgba(0,0,0,0.95); }
    .hero { position: absolute; z-index: 25; left: 0; right: 0; top: 700px; text-align: center; }
    .hero-in { font-family: "Anton", sans-serif; font-size: 186px; letter-spacing: -2px; color: #f7ecd7; line-height: 1.0; text-shadow: 0 0 80px rgba(255,170,70,0.55), 0 10px 54px rgba(0,0,0,0.95); will-change: transform, filter; }
"""
s2_body = layers("b", 4.5, [("bg", "assets/img/bg_trono.png", 0, 4.5)],
                 [("fg", "assets/img/fg_nubes.png", 0, 4.5)])
s2_body += """    <div id="b-setup" class="clip setup" data-start="0" data-duration="4.5" data-track-index="14">
      <span class="mask"><span class="maskin" id="b-setup-in">LA BIBLIA LO RESUME EN UNA PALABRA:</span></span>
    </div>
    <div id="b-hero" class="clip hero" data-start="0" data-duration="4.5" data-track-index="15">
      <div class="hero-in" id="b-hero-in">SOBERANÍA</div>
    </div>
"""
s2_js = """
    // cámara: hereda el vector (entra a mitad de empuje), cola softLand y empuje lento
    tl.fromTo("#b-cam", { scale: 1.20 }, { scale: 1.13, duration: 0.6, ease: "power3.out" }, 0);
    tl.to("#b-cam", { scale: 1.17, duration: 3.9, ease: "none" }, 0.6);
    tl.fromTo("#b-bg-img", { y: -4 }, { y: -14, duration: 4.5, ease: "none" }, 0);
    tl.fromTo("#b-fg-img", { y: 4 }, { y: -20, duration: 4.5, ease: "none" }, 0);
    tl.fromTo("#b-pulse", { opacity: 0.2 }, { opacity: 0.6, duration: 2.25, ease: "sine.inOut", yoyo: true, repeat: 1 }, 0);
    // línea de planteamiento: sube softLand desde 0,05 H + blur 5 px + opacidad ayudante 5 f
    tl.fromTo("#b-setup-in", { yPercent: 112, opacity: 0.3 }, { yPercent: 0, opacity: 1, duration: 0.4, ease: "power3.out" }, 0.15);
    tl.fromTo("#b-setup-in", { filter: "blur(5px)" }, { filter: "blur(0px)", duration: 0.233, ease: "power1.out" }, 0.15);
    // HÉROE: llega desde sobreescala 3,2x con snapSettle (24 f); el blur se aclara en 7 f
    tl.fromTo("#b-hero-in", { scale: 3.2, opacity: 0.25, filter: "blur(14px)" },
      { scale: 1.05, opacity: 1, duration: 0.8, ease: "expo.out" }, 2.95);
    tl.to("#b-hero-in", { filter: "blur(0px)", duration: 0.233, ease: "power1.out" }, 2.95);
    // EL ÚNICO RESORTE DEL VIDEO: popOver +5% al asentarse la palabra héroe
    tl.to("#b-hero-in", { scale: 1.10, duration: 0.4, ease: "power2.out" }, 3.75);
    tl.to("#b-hero-in", { scale: 1.05, duration: 0.5, ease: "power1.out" }, 4.15);
    // la línea de planteamiento sale accelExit; el héroe se corta EN MOVIMIENTO (retorno del resorte)
    tl.to("#b-setup", { y: -60, opacity: 0, duration: 0.4, ease: "power2.in" }, 3.95);
"""

# ================= S3 · LÍNEAS CINÉTICAS (7,7 s) =================
s3_css = BASE_CSS + """
    .kicker { position: absolute; z-index: 24; left: 90px; right: 90px; top: 470px; text-align: center; }
    .kicker span { font-family: "Anton", sans-serif; font-size: 54px; letter-spacing: 6px; color: #ffd97a; text-shadow: 0 4px 26px rgba(0,0,0,0.95); }
    .kline { position: absolute; z-index: 25; left: 90px; right: 90px; top: 800px; text-align: center; font-family: "Anton", sans-serif; font-size: 116px; letter-spacing: 1px; color: #f7ecd7; line-height: 1.1; text-shadow: 0 0 60px rgba(255,150,60,0.4), 0 8px 44px rgba(0,0,0,0.95); }
    .kline.big { font-size: 140px; top: 770px; }
"""
BEATS = [  # (fondo, inicio, fin, texto_html, clase)
    ("assets/img/bg_cielo.png",    0.0, 2.3, 'SOBRE LOS <span class="kw" id="c-kw1">CIELOS</span>', ""),
    ("assets/img/bg_naciones.png", 2.3, 3.9, 'SOBRE LAS <span class="kw" id="c-kw2">NACIONES</span>', ""),
    ("assets/img/bg_tormenta.png", 3.9, 5.5, 'SOBRE LAS <span class="kw" id="c-kw3">TORMENTAS</span>', ""),
    ("assets/img/bg_vida.png",     5.5, 7.7, 'SOBRE <span class="kw" id="c-kw4">TU&nbsp;VIDA</span>', "big"),
]
s3_bgs = [(f"bg{i+1}", src, st, round(en - st, 2)) for i, (src, st, en, _, _) in enumerate(BEATS)]
s3_body = layers("c", 7.7, s3_bgs, [("rain", "assets/img/fg_lluvia.png", 3.9, 1.6)])
s3_body += """    <div id="c-kick" class="clip kicker" data-start="0" data-duration="2.3" data-track-index="14">
      <span class="mask"><span class="maskin" id="c-kick-in">ÉL REINA</span></span>
    </div>
"""
for i, (src, st, en, txt, cls) in enumerate(BEATS):
    s3_body += f"""    <div id="c-l{i+1}" class="clip kline {cls}" data-start="{st}" data-duration="{round(en-st,2)}" data-track-index="15">
      <span class="mask"><span class="maskin" id="c-l{i+1}-in">{txt}</span></span>
    </div>
"""
s3_js = """
    // cámara: golpe de 1 f + cola softLand en CADA cambio de fondo (interrupción de patrón)
    tl.fromTo("#c-cam", { scale: 1.10 }, { scale: 1.13, duration: 2.3, ease: "none" }, 0);
    tl.set("#c-cam", { scale: 1.20 }, 2.3);
    tl.to("#c-cam", { scale: 1.16, duration: 0.45, ease: "power3.out" }, 2.31);
    tl.to("#c-cam", { scale: 1.19, duration: 1.14, ease: "none" }, 2.76);
    tl.set("#c-cam", { scale: 1.26 }, 3.9);
    tl.to("#c-cam", { scale: 1.21, duration: 0.45, ease: "power3.out" }, 3.91);
    tl.to("#c-cam", { scale: 1.24, duration: 1.14, ease: "none" }, 4.36);
    tl.set("#c-cam", { scale: 1.31 }, 5.5);
    tl.to("#c-cam", { scale: 1.25, duration: 0.45, ease: "power3.out" }, 5.51);
    tl.to("#c-cam", { scale: 1.27, duration: 2.2, ease: "none" }, 5.96);
    // derivas por fondo (cada fondo nace ya en movimiento)
    tl.fromTo("#c-bg1-img", { y: 0 }, { y: -9, duration: 2.3, ease: "none" }, 0);
    tl.fromTo("#c-bg2-img", { y: -3 }, { y: -12, duration: 1.6, ease: "none" }, 2.3);
    tl.fromTo("#c-bg3-img", { y: 0, x: 0 }, { y: -8, x: -6, duration: 1.6, ease: "none" }, 3.9);
    tl.fromTo("#c-bg4-img", { y: -2 }, { y: -13, duration: 2.2, ease: "none" }, 5.5);
    // lluvia de la tormenta: cae en diagonal durante su golpe
    tl.fromTo("#c-rain-img", { y: -70, x: 20, opacity: 0.9 }, { y: 130, x: -25, duration: 1.6, ease: "none" }, 3.9);
    tl.fromTo("#c-pulse", { opacity: 0.15 }, { opacity: 0.55, duration: 1.9, ease: "sine.inOut", yoyo: true, repeat: 3 }, 0);
    // kicker ÉL REINA: máscara softLand
    tl.fromTo("#c-kick-in", { yPercent: 112, opacity: 0.3 }, { yPercent: 0, opacity: 1, duration: 0.4, ease: "power3.out" }, 0.1);
    tl.to("#c-kick", { opacity: 0, duration: 0.3, ease: "power2.in" }, 1.95);
"""
# líneas: revelado por máscara (12 f) + salto de palabra clave en su sílaba tónica + salida accelExit 4 f
JUMPS = [1.8, 3.55, 5.15, 6.5]
for i, (src, st, en, txt, cls) in enumerate(BEATS):
    s3_js += f'    tl.fromTo("#c-l{i+1}-in", {{ yPercent: 112, opacity: 0.3 }}, {{ yPercent: 0, opacity: 1, duration: 0.4, ease: "power3.out" }}, {st});\n'
    s3_js += f'    tl.fromTo("#c-kw{i+1}", {{ y: 18 }}, {{ y: 0, duration: 0.4, ease: "power4.out" }}, {JUMPS[i]});\n'
    if i < 3:
        s3_js += f'    tl.to("#c-l{i+1}", {{ y: -40, opacity: 0, duration: 0.13, ease: "power3.in" }}, {round(en - 0.13, 2)});\n'

# ================= S4 · DOCUMENTO DEL VERSÍCULO (6,6 s) =================
s4_css = BASE_CSS + """
    .doc { position: absolute; z-index: 20; left: 0; right: 0; top: 600px; display: flex; flex-direction: column; align-items: center; }
    .doc-pill { font-family: "Anton", sans-serif; font-size: 34px; letter-spacing: 5px; color: #e8b64c; background: #0d0b08; border: 2px solid rgba(217,164,65,0.55); border-radius: 999px; padding: 12px 36px 10px; margin-bottom: 26px; box-shadow: 0 10px 34px rgba(0,0,0,0.75); will-change: transform; }
    .doc-card { width: 880px; background: linear-gradient(168deg, #f2e7cb 0%, #ead9b8 55%, #e2cfa5 100%); color: #1d1710; font-family: "SerifVerso", serif; font-size: 47px; line-height: 1.45; text-align: center; padding: 44px 50px; border-radius: 8px; box-shadow: 0 30px 70px rgba(0,0,0,0.8), inset 0 0 60px rgba(146,110,52,0.25); will-change: transform, filter; }
    .doc-num { font-family: "SerifVersoB", serif; color: #b3372c; font-size: 0.72em; vertical-align: super; margin-right: 8px; }
    .vline { display: block; }
"""
s4_body = layers("d", 6.6, [("bg", "assets/img/bg_cielo.png", 0, 6.6)],
                 [("fg", "assets/img/fg_nubes.png", 0, 6.6)])
s4_body += """    <div id="d-doc" class="clip doc" data-start="0.45" data-duration="6.15" data-track-index="20">
      <div class="doc-pill" id="d-pill">SALMO 103:19</div>
      <div class="doc-card" id="d-card">
        <span class="mask vline"><span class="maskin" id="d-v1"><span class="doc-num">19</span>Jehová estableció en los cielos su trono,</span></span>
        <span class="mask vline"><span class="maskin" id="d-v2">Y su reino domina sobre todos.</span></span>
      </div>
    </div>
"""
s4_js = """
    // GOLPE DE CÁMARA de 1 fotograma (razón 0,77) + cola softLand de 0,55 s
    tl.set("#d-cam", { scale: 1.30 }, 0);
    tl.to("#d-cam", { scale: 1.21, duration: 0.55, ease: "power3.out" }, 0.03);
    tl.to("#d-cam", { scale: 1.24, duration: 6.05, ease: "none" }, 0.58);
    tl.fromTo("#d-bg-img", { y: -3 }, { y: -13, duration: 6.6, ease: "none" }, 0);
    tl.fromTo("#d-fg-img", { y: 3 }, { y: -21, duration: 6.6, ease: "none" }, 0);
    tl.fromTo("#d-pulse", { opacity: 0.2 }, { opacity: 0.55, duration: 2.2, ease: "sine.inOut", yoyo: true, repeat: 2 }, 0);
    // documento: cascada pastilla -> tarjeta (3 f); la tarjeta sube softLand ya a mitad de camino
    tl.fromTo("#d-pill", { y: 60, opacity: 0.3 }, { y: 0, opacity: 1, duration: 0.4, ease: "power3.out" }, 0.45);
    tl.fromTo("#d-card", { y: 560, opacity: 0.3 }, { y: 0, opacity: 1, duration: 0.5, ease: "power3.out" }, 0.55);
    tl.fromTo("#d-card", { filter: "blur(6px)" }, { filter: "blur(0px)", duration: 0.233, ease: "power1.out" }, 0.55);
    // el versículo-documento entra COMPLETO: dos líneas por máscara, desfase 5 f (no karaoke)
    tl.fromTo("#d-v1", { yPercent: 112 }, { yPercent: 0, duration: 0.4, ease: "power3.out" }, 1.15);
    tl.fromTo("#d-v2", { yPercent: 112 }, { yPercent: 0, duration: 0.4, ease: "power3.out" }, 1.32);
"""

# ================= S5 · CIERRE CON LLAMADO (6,6 s) =================
WORDS = ["SI", "QUIERES", "MÁS,", "COMPARTE", "Y", "SIGUE", "ESTA", "CUENTA", "PARA", "MÁS"]
WTIMES = [0.55, 0.82, 1.08, 1.35, 1.62, 1.95, 2.28, 2.62, 2.95, 3.28]  # huecos 8,8,8,8,10,10,10,10,10 f
def word_spans(idxs):
    return " ".join(f'<span class="mask wmask"><span class="maskin" id="e-w{i}">{WORDS[i]}</span></span>' for i in idxs)
s5_css = BASE_CSS + """
    .card { position: absolute; z-index: 22; left: 90px; right: 90px; top: 480px; background: rgba(8,5,2,0.88); border: 2px solid rgba(217,164,65,0.6); border-radius: 16px; padding: 52px 44px 46px; text-align: center; box-shadow: 0 24px 60px rgba(0,0,0,0.85); will-change: transform, filter; }
    .cline { font-family: "Anton", sans-serif; font-size: 63px; letter-spacing: 2px; color: #f7ecd7; line-height: 1.28; text-shadow: 0 4px 26px rgba(0,0,0,0.9); }
    .wmask { display: inline-block; overflow: hidden; vertical-align: bottom; }
    .wmask .maskin { display: inline-block; }
    .sello { position: absolute; z-index: 26; left: 0; right: 0; top: 1050px; display: flex; justify-content: center; }
    .sello-in { border: 6px solid #c22f24; color: #e0483a; font-family: "Anton", sans-serif; font-size: 66px; letter-spacing: 4px; padding: 22px 42px 16px; border-radius: 10px; background: rgba(20,4,2,0.55); text-shadow: 0 4px 30px rgba(0,0,0,0.9); box-shadow: 0 24px 60px rgba(0,0,0,0.8), inset 0 0 40px rgba(194,47,36,0.25); will-change: transform; }
    .firma { position: absolute; z-index: 25; left: 60px; right: 60px; top: 1420px; text-align: center; font-family: "Anton", sans-serif; font-size: 31px; letter-spacing: 6px; color: rgba(240,230,210,0.92); line-height: 1.5; text-shadow: 0 4px 20px rgba(0,0,0,0.95); }
"""
s5_body = layers("e", 6.6, [("bg", "assets/img/bg_cielo.png", 0, 6.6)],
                 [("fg", "assets/img/fg_nubes.png", 0, 6.6)])
s5_body += f"""    <div id="e-card" class="clip card" data-start="0.25" data-duration="6.35" data-track-index="20">
      <div class="cline">{word_spans([0,1,2])}</div>
      <div class="cline">{word_spans([3,4,5])}</div>
      <div class="cline">{word_spans([6,7,8,9])}</div>
    </div>
    <div id="e-sello" class="clip sello" data-start="4.7" data-duration="1.9" data-track-index="26">
      <div class="sello-in" id="e-sello-in">¡ÉL REINA!</div>
    </div>
    <div id="e-firma" class="clip firma" data-start="4.85" data-duration="1.75" data-track-index="25">
      <span class="mask"><span class="maskin" id="e-firma-in">MINISTERIO TIEMPO DE AVIVAMIENTO</span></span>
    </div>
"""
s5_js = """
    tl.fromTo("#e-cam", { scale: 1.05 }, { scale: 1.12, duration: 6.6, ease: "none" }, 0);
    tl.fromTo("#e-bg-img", { y: 0 }, { y: -10, duration: 6.6, ease: "none" }, 0);
    tl.fromTo("#e-fg-img", { y: 5 }, { y: -17, duration: 6.6, ease: "none" }, 0);
    tl.fromTo("#e-pulse", { opacity: 0.2 }, { opacity: 0.55, duration: 2.2, ease: "sine.inOut", yoyo: true, repeat: 2 }, 0);
    // la tarjeta LLEGA EN MOVIMIENTO (whip power3.out) traída por el corte, no por fundido
    tl.fromTo("#e-card", { x: -170, opacity: 0.25, filter: "blur(10px)" }, { x: 0, opacity: 1, duration: 0.3, ease: "power3.out" }, 0.25);
    tl.to("#e-card", { filter: "blur(0px)", duration: 0.233, ease: "power1.out" }, 0.25);
"""
for i, t in enumerate(WTIMES):
    s5_js += f'    tl.fromTo("#e-w{i}", {{ yPercent: 112 }}, {{ yPercent: 0, duration: 0.35, ease: "power3.out" }}, {t});\n'
s5_js += """
    // sello: estampa snapSettle SIN resorte (el único resorte ya se gastó en el héroe)
    tl.fromTo("#e-sello-in", { scale: 1.7, rotation: -20, opacity: 0 }, { scale: 1, rotation: -7, opacity: 1, duration: 0.4, ease: "expo.out" }, 4.75);
    // firma: sube softLand desde 0,05 H; se asienta a los 5,3 s -> sostenimiento final 1,3 s (G3)
    tl.fromTo("#e-firma-in", { yPercent: 112, opacity: 0.3 }, { yPercent: 0, opacity: 1, duration: 0.4, ease: "power3.out" }, 4.9);
"""

SCENES = [("s1", 4.6, s1_css, s1_body, s1_js), ("s2", 4.5, s2_css, s2_body, s2_js),
          ("s3", 7.7, s3_css, s3_body, s3_js), ("s4", 6.6, s4_css, s4_body, s4_js),
          ("s5", 6.6, s5_css, s5_body, s5_js)]
for cid, dur, css, body, js in SCENES:
    open(f"compositions/{cid}.html", "w").write(comp(cid, dur, css, body, js))
    print("comp", cid)

STARTS = [0.0, 4.6, 9.1, 16.8, 23.4]
def root(dur_total, scene_ids, audios, fname):
    hosts = ""
    for i, (cid, dur, *_rest) in enumerate([s for s in SCENES if s[0] in scene_ids]):
        st = STARTS[int(cid[1]) - 1]
        if fname == "render2.html":
            st = round(st - 16.8, 2)
        hosts += f'      <div id="{cid}" class="clip" data-composition-id="{cid}" data-composition-src="compositions/{cid}.html" data-start="{st}" data-duration="{dur}" data-track-index="{i+1}" data-track-kind="graphics" data-width="1080" data-height="1920"></div>\n'
    au = ""
    for aid, src, st, du, vol, trk in audios:
        au += f'      <audio id="{aid}" class="clip" data-start="{st}" data-duration="{du}" data-track-index="{trk}" data-volume="{vol}" src="{src}"></audio>\n'
    html = f"""<!doctype html>
<html lang="es">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=1080, height=1920" />
    <script src="assets/gsap.min.js"></script>
    <style>
      * {{ margin: 0; padding: 0; box-sizing: border-box; }}
      html, body {{ margin: 0; width: 1080px; height: 1920px; overflow: hidden; background: #060302; }}
      #root {{ position: relative; width: 100%; height: 100%; }}
      .vig-global {{ position: absolute; inset: 0; background: radial-gradient(ellipse at 50% 46%, rgba(0,0,0,0) 52%, rgba(2,1,0,0.34) 82%, rgba(0,0,0,0.62) 100%); }}
    </style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="{dur_total}" data-width="1080" data-height="1920">
{hosts}      <div id="vig-global" class="clip" data-start="0" data-duration="{dur_total}" data-track-index="50" data-track-kind="graphics"><div class="vig-global"></div></div>
{au}    </div>
    <script>
      window.__timelines = window.__timelines || {{}};
      window.__timelines["main"] = gsap.timeline({{ paused: true }});
    </script>
  </body>
</html>
"""
    open(fname, "w").write(html)
    print("root", fname)

ALL_AUDIO = [("voz-n1", "assets/voz/n1.mp3", 0.35, 3.96, 1, 11),
             ("voz-n2", "assets/voz/n2.mp3", 4.95, 3.84, 1, 12),
             ("voz-n3", "assets/voz/n3.mp3", 9.45, 6.60, 1, 13),
             ("voz-n4", "assets/voz/n4.mp3", 17.15, 5.88, 1, 14),
             ("voz-n5", "assets/voz/n5.mp3", 24.0, 3.96, 1, 15),
             ("sfx-w1", "assets/sfx/whoosh.mp3", 4.57, 2.9, 0.22, 30),
             ("sfx-w2", "assets/sfx/whoosh.mp3", 9.07, 2.9, 0.22, 31),
             ("sfx-w3", "assets/sfx/whoosh.mp3", 16.77, 2.9, 0.22, 32),
             ("sfx-imp", "assets/sfx/impact.mp3", 28.15, 1.5, 0.5, 38)]
root(30.0, ["s1", "s2", "s3", "s4", "s5"], ALL_AUDIO, "index.html")
root(16.8, ["s1", "s2", "s3"], [a for a in ALL_AUDIO if a[0] in ("voz-n1", "voz-n2", "voz-n3", "sfx-w1", "sfx-w2")], "render1.html")
R2 = [("voz-n4", "assets/voz/n4.mp3", 0.35, 5.88, 1, 14),
      ("voz-n5", "assets/voz/n5.mp3", 7.2, 3.96, 1, 15),
      ("sfx-w3", "assets/sfx/whoosh.mp3", 0.0, 2.9, 0.22, 32),
      ("sfx-imp", "assets/sfx/impact.mp3", 11.35, 1.5, 0.5, 38)]
root(13.2, ["s4", "s5"], R2, "render2.html")
open("meta.json", "w").write('{"id":"video-soberania","name":"SOBERANÍA — muestra motion graphics","createdAt":"2026-12-02T14:20:00.000Z"}')
print("LISTO")
