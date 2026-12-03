#!/bin/bash
# RE-ENSAMBLE v2 del cierre — corrección del Público 2 (post, sin regenerar):
# tarjeta versículo 8->7 s · tarjeta esperanza 7->5 s · créditos reconstruidos
# para rodar COMPLETOS en 6 s (antes 9 s). Historia y voz intactas.
# Nuevo mapa de cierre: F7 122,34-129,34 · F8 129,34-134,34 · F9 134,34-140,34
# Total: 140,34 s
set -e
cd ~/workspace/corto-el-nino-ciego
FIN=build/final
ENC="-c:v libx264 -preset medium -crf 16 -pix_fmt yuv420p -r 24 -an"

tarjeta() { # $1 png $2 out $3 dur $4 fadeout_start
  if [ -f "$2" ]; then echo "skip $2"; return; fi
  local nf=$(awk "BEGIN{print int($3*24)}")
  ffmpeg -v error -loop 1 -i "$1" -vf \
   "scale=1440:2560:flags=lanczos,crop=w='1440/(1.00+0.03*n/$nf)':h='2560/(1.00+0.03*n/$nf)':x='(iw-ow)/2':y='(ih-oh)/2',scale=720:1280:flags=lanczos,fps=24,fade=t=in:st=0:d=0.6:c=black,fade=t=out:st=$4:d=0.7:c=black,format=yuv420p" \
   -t "$3" $ENC "$2" -y
  echo "ok $2"
}
tarjeta build/tarjeta_versiculo.png $FIN/f7b.mp4 7 6.3
tarjeta build/tarjeta_esperanza.png $FIN/f8b.mp4 5 4.3

# Créditos: la tira (1560 px) debe recorrer 1280+1560=2840 px en 6 s
if [ ! -f $FIN/f9b.mp4 ]; then
  ffmpeg -v error -f lavfi -i color=c=black:s=720x1280:r=24:d=6 -i build/creditos.png \
   -filter_complex "[0][1]overlay=0:'1280-2840*n/144':format=auto,fade=t=in:st=0:d=0.5:c=black,format=yuv420p" \
   -t 6 $ENC $FIN/f9b.mp4 -y
  echo "ok $FIN/f9b.mp4"
fi

cat > $FIN/lista_final_v2.txt <<EOF
file 'f1.mp4'
file 'f2.mp4'
file 'f3.mp4'
file 'f4.mp4'
file 'f5.mp4'
file 'f6.mp4'
file 'f7b.mp4'
file 'f8b.mp4'
file 'f9b.mp4'
EOF
ffmpeg -v error -f concat -safe 0 -i $FIN/lista_final_v2.txt -c copy build/video_final2_base.mp4 -y
echo "video_final2_base: $(ffprobe -v error -show_entries format=duration -of csv=p=0 build/video_final2_base.mp4) s"
