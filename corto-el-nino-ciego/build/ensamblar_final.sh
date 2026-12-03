#!/bin/bash
# ENSAMBLE FINAL con voz — «EL NIÑO QUE NO VEÍA»
# Sincronía medida con Whisper (build/transcripcion.json) + silencios reales.
# La narración (130,77 s) entra con offset +0,30 s. Mapa final (24 fps):
#  F1 intro+escuela  0,00-32,50   (P1 0,30-16,24 · P2 16,73-30,98)
#  F2 orfanato      32,50-50,42   (P3 31,88-46,50 · P4 desde 46,98)
#  F3 mendicidad    50,42-74,80   (P4 fin 58,43 · P5 59,14-74,60)
#  F4 cruce         74,80-91,26   (P6 75,26-91,40)
#  F5 la mano       91,26-107,06  (P7 91,70-106,72 · «eres sano» termina 106,72
#                                  = inicio del fundido a blanco -> COLOR)
#  F6 color         107,06-122,34 (P8 107,33-124,16 · P9 desde 124,38)
#  F7 versículo     122,34-130,34 (P9 cierra sobre la tarjeta)
#  F8 esperanza     130,34-137,34 (línea APROBADA por Darrin 2026-12-02, segmento propio)
#  F9 créditos      137,34-146,34
# Total: 146,34 s
set -e
cd ~/workspace/corto-el-nino-ciego
SG=build/segmentos; FIN=build/final; mkdir -p "$FIN"
ENC="-c:v libx264 -preset medium -crf 16 -pix_fmt yuv420p -r 24 -an"

seg() { # $1 in $2 out $3 factor $4 dur
  if [ -f "$2" ]; then echo "skip $2"; return; fi
  ffmpeg -v error -i "$1" -vf "setpts=PTS*$3,fps=24,trim=duration=$4,format=yuv420p" $ENC "$2" -y
  echo "ok $2"
}
seg $SG/s1_fix.mp4 $FIN/f1.mp4 1.30000 32.50
seg $SG/s2_fix.mp4 $FIN/f2.mp4 0.91897 17.92
seg $SG/s3_fix.mp4 $FIN/f3.mp4 1.36392 24.38
seg $SG/s4.mp4     $FIN/f4.mp4 1.15509 16.46
seg $SG/s5.mp4     $FIN/f5.mp4 1.24328 15.80
seg $SG/s6.mp4     $FIN/f6.mp4 1.01025 15.28

tarjeta() { # $1 png $2 out $3 dur $4 fadeout_start
  if [ -f "$2" ]; then echo "skip $2"; return; fi
  local nf=$(awk "BEGIN{print int($3*24)}")
  ffmpeg -v error -loop 1 -i "$1" -vf \
   "scale=1440:2560:flags=lanczos,crop=w='1440/(1.00+0.03*n/$nf)':h='2560/(1.00+0.03*n/$nf)':x='(iw-ow)/2':y='(ih-oh)/2',scale=720:1280:flags=lanczos,fps=24,fade=t=in:st=0:d=0.6:c=black,fade=t=out:st=$4:d=0.7:c=black,format=yuv420p" \
   -t "$3" $ENC "$2" -y
  echo "ok $2"
}
tarjeta build/tarjeta_versiculo.png $FIN/f7.mp4 8 7.3
tarjeta build/tarjeta_esperanza.png $FIN/f8.mp4 7 6.3

seg $SG/s8_fix.mp4 $FIN/f9.mp4 0.90000 9.00

cat > $FIN/lista_final.txt <<EOF
file 'f1.mp4'
file 'f2.mp4'
file 'f3.mp4'
file 'f4.mp4'
file 'f5.mp4'
file 'f6.mp4'
file 'f7.mp4'
file 'f8.mp4'
file 'f9.mp4'
EOF
ffmpeg -v error -f concat -safe 0 -i $FIN/lista_final.txt -c copy build/video_final_base.mp4 -y
echo "video_final_base: $(ffprobe -v error -show_entries format=duration -of csv=p=0 build/video_final_base.mp4) s"
