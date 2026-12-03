#!/bin/bash
# Ensamble de «LA JOVEN DEL PUENTE» por segmentos (regla de la casa).
# Mapa fijo: historia 0-121.5 · tarjeta 121.5-128.5 · créditos 128.5-138.5
set -e
cd ~/workspace/corto-la-joven-del-puente
CL=clips
SG=build/segmentos
mkdir -p "$SG"
C1=$CL/media-generation-c1-pov-apertura-0-28441c78-0a98-473f-8c1c-7935bea20d4b.mp4
C2=$CL/media-generation-c2-el-hombre-llega-0-dff6c440-ebe9-4c4b-bc70-9a4966c977bf.mp4
C3=$CL/media-generation-c3-dos-planos-0-82637a7c-6c49-43fd-89fb-a758486b3415.mp4
C4=$CL/media-generation-c4-el-rey-0-68f09f03-8192-4bc1-a321-148823b57ef2.mp4
C5=$CL/media-generation-c5-la-lagrima-0-e77766af-5474-4617-bbe0-ef44fb1b1208.mp4
C6=$CL/media-generation-c6-el-rescate-0-8e30c52f-92b5-47a8-aeda-e161819c96de.mp4
ENC="-c:v libx264 -preset medium -crf 16 -pix_fmt yuv420p -r 24 -an"
GRADE="eq=saturation=0.82:brightness=-0.02"

# zoom sobre el clip en movimiento: crop animado sobre upscale 2x.
# $1=in $2=out $3=factor_setpts $4=z0 $5=z1 $6=frames_fuente $7=dur $8=extra_vf $9=ss_in
seg() {
  local in="$1" out="$2" f="$3" z0="$4" z1="$5" nf="$6" dur="$7" extra="$8" ss="${9:-0}"
  if [ -f "$out" ]; then echo "skip $out"; return; fi
  local vf="scale=1440:2560:flags=lanczos,setpts=PTS*$f,crop=w='1440/($z0+($z1-$z0)*n/$nf)':h='2560/($z0+($z1-$z0)*n/$nf)':x='(iw-ow)/2':y='(ih-oh)/2',scale=720:1280:flags=lanczos,fps=24,trim=duration=$dur"
  [ -n "$extra" ] && vf="$vf,$extra"
  vf="$vf,format=yuv420p"
  ffmpeg -v error -ss "$ss" -i "$in" -vf "$vf" -t "$dur" $ENC "$out" -y
  echo "ok $out"
}

# A: C1 POV->tercera persona, 21.2 s (luego lleva el parpadeo)
seg "$C1" $SG/a.mp4 2.12 1.00 1.08 240 21.2 ""
# A + máscaras de párpados (primeros 4 s)
if [ ! -f $SG/a_blink.mp4 ]; then
  ffmpeg -v error -i $SG/a.mp4 -framerate 24 -i build/parpadeo/p_%03d.png \
    -filter_complex "[0][1]overlay=0:0:repeatlast=0:format=auto" \
    -c:v libx264 -preset medium -crf 16 -pix_fmt yuv420p -r 24 -an $SG/a_blink.mp4 -y
  echo "ok a_blink"
fi
# B: C2 llegada, 15.4 s, grado suave (vestuario)
seg "$C2" $SG/b.mp4 1.54 1.00 1.10 240 15.4 "$GRADE"
# C: C3 dos planos, 16.3 s, sale a blanco (match en la luz)
seg "$C3" $SG/c.mp4 1.63 1.02 1.14 240 16.3 "$GRADE,fade=t=out:st=15.9:d=0.4:c=white"
# D: C4 el Rey, 13.0 s, entra y sale de blanco (destello entre nubes)
seg "$C4" $SG/d.mp4 1.30 1.00 1.12 240 13.0 "fade=t=in:st=0:d=0.4:c=white,fade=t=out:st=12.6:d=0.4:c=white"
# E: C3 otra vez (L6), plano más cerrado, 12.3 s desde 1.5 s del clip
seg "$C3" $SG/e.mp4 1.447 1.18 1.30 204 12.3 "$GRADE,fade=t=in:st=0:d=0.4:c=white" 1.5
# F: C5 la lágrima, 18.6 s, push-in lento al rostro
seg "$C5" $SG/f.mp4 1.86 1.05 1.20 240 18.6 ""
# G: C6 manos y paso atrás, 11.6 s
seg "$C6" $SG/g.mp4 1.16 1.00 1.08 240 11.6 ""
# H: C6 abrazo (desde 3 s), pull-back, 13.1 s, sale a blanco cálido
seg "$C6" $SG/h.mp4 1.871 1.22 1.04 168 13.1 "fade=t=out:st=12.3:d=0.8:c=white" 3
# I: tarjeta versículo + esperanza, 7.0 s
if [ ! -f $SG/i.mp4 ]; then
  ffmpeg -v error -loop 1 -i build/tarjeta_cierre.png -vf \
   "scale=1440:2560:flags=lanczos,crop=w='1440/(1.00+0.03*n/168)':h='2560/(1.00+0.03*n/168)':x='(iw-ow)/2':y='(ih-oh)/2',scale=720:1280:flags=lanczos,fps=24,fade=t=in:st=0:d=0.6:c=white,fade=t=out:st=6.3:d=0.7:c=black,format=yuv420p" \
   -t 7 $ENC $SG/i.mp4 -y
  echo "ok i"
fi
# J: créditos rodantes sobre negro, 10.0 s
if [ ! -f $SG/j.mp4 ]; then
  ffmpeg -v error -f lavfi -i color=c=black:s=720x1280:r=24:d=10 -i build/creditos.png \
   -filter_complex "[0][1]overlay=0:'1280-190*n/24':format=auto,fade=t=in:st=0:d=0.5:c=black,format=yuv420p" \
   -t 10 $ENC $SG/j.mp4 -y
  echo "ok j"
fi

# ---------------- concat de segmentos (sin audio)
cat > $SG/lista.txt <<EOF
file 'a_blink.mp4'
file 'b.mp4'
file 'c.mp4'
file 'd.mp4'
file 'e.mp4'
file 'f.mp4'
file 'g.mp4'
file 'h.mp4'
file 'i.mp4'
file 'j.mp4'
EOF
ffmpeg -v error -f concat -safe 0 -i $SG/lista.txt -c copy build/video_sin_audio.mp4 -y
echo "video_sin_audio: $(ffprobe -v error -show_entries format=duration -of csv=p=0 build/video_sin_audio.mp4) s"

# ---------------- pista de narración (mapa fijo, pausas 0,7 s)
ffmpeg -v error \
 -f lavfi -i anullsrc=r=48000:cl=stereo \
 -i audio/l1.mp3 -i audio/l2.mp3 -i audio/l3.mp3 -i audio/l4.mp3 -i audio/l5.mp3 \
 -i audio/l6.mp3 -i audio/l7.mp3 -i audio/l8.mp3 -i audio/l9.mp3 \
 -filter_complex "\
[1]aresample=48000,adelay=0|0[a1];\
[2]aresample=48000,adelay=13300|13300[a2];\
[3]aresample=48000,adelay=21900|21900[a3];\
[4]aresample=48000,adelay=36600|36600[a4];\
[5]aresample=48000,adelay=52900|52900[a5];\
[6]aresample=48000,adelay=65900|65900[a6];\
[7]aresample=48000,adelay=78200|78200[a7];\
[8]aresample=48000,adelay=96800|96800[a8];\
[9]aresample=48000,adelay=108400|108400[a9];\
[0][a1][a2][a3][a4][a5][a6][a7][a8][a9]amix=inputs=10:normalize=0,atrim=0:138.5[aout]" \
 -map "[aout]" -c:a pcm_s16le build/narracion.wav -y
echo "narracion.wav lista"

# ---------------- medición de sonoridad (pase 1)
ffmpeg -i build/narracion.wav -af loudnorm=I=-14.5:TP=-1.8:LRA=11:print_format=json -f null - 2>&1 | tail -14
