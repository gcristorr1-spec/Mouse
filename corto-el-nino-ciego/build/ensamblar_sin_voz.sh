#!/bin/bash
# Ensamble SIN VOZ de «EL NIÑO QUE NO VEÍA» — avance visual (regla de la casa:
# por segmentos, unidos después). Tiempos provisionales de la lectura de prueba;
# el corte final se sincroniza a la toma real de Rafael (ElevenLabs).
# Ley visual: C1–C5 POV + NEGATIVO (monocromo invertido, siluetas borrosas);
# C6 florece a COLOR. Recortes POV para excluir perfiles del protagonista.
set -e
cd ~/workspace/corto-el-nino-ciego
CL=clips; SG=build/segmentos; mkdir -p "$SG"
C1=$(ls $CL/*c1-escuela*.mp4); C2=$(ls $CL/*c2-orfanato*.mp4); C3=$(ls $CL/*c3-mendicidad*.mp4)
C4=$(ls $CL/*c4-cruce*.mp4);  C5=$(ls $CL/*c5-la-mano*.mp4);  C6=$(ls $CL/*c6-ojos*.mp4)
ENC="-c:v libx264 -preset medium -crf 16 -pix_fmt yuv420p -r 24 -an"
NEG="hue=s=0,negate,gblur=sigma=6,eq=contrast=1.08:brightness=0.03,vignette=angle=PI/5"
NEG5="hue=s=0,negate,gblur=sigma=3.5,eq=contrast=1.08:brightness=0.05,vignette=angle=PI/5"
ZOOM="crop=w='1440/(1.00+0.07*n/NF)':h='2560/(1.00+0.07*n/NF)':x='(iw-ow)/2':y='(ih-oh)/2',scale=720:1280:flags=lanczos"

segneg() { # $1 in $2 out $3 crop $4 factor $5 dur $6 negchain $7 extra $8 ss $9 srcdur_frames
  local in="$1" out="$2" crp="$3" f="$4" dur="$5" neg="$6" extra="$7" ss="${8:-0}"
  if [ -f "$out" ]; then echo "skip $out"; return; fi
  local nf=$(awk "BEGIN{print int($dur*24)}")
  local vf="crop=$crp,scale=1440:2560:flags=lanczos,setpts=PTS*$f"
  [ -n "$extra" ] && vf="$vf,$extra"
  vf="$vf,crop=w='1440/(1.00+0.07*n/$nf)':h='2560/(1.00+0.07*n/$nf)':x='(iw-ow)/2':y='(ih-oh)/2',scale=720:1280:flags=lanczos,fps=24,trim=duration=$dur,$neg,format=yuv420p"
  ffmpeg -v error -ss "$ss" -i "$in" -vf "$vf" -t "$dur" $ENC "$out" -y
  echo "ok $out"
}

# S1 · C1 escuela (L1+L2) 27.48 s — caída simulada al empujón (~20 s) y levantada
segneg "$C1" $SG/s1.mp4 "405:720:315:280" 2.748 27.48 "$NEG" \
  "rotate=angle='0.12*exp(-pow((t-20.0)/0.5,2))-0.05*exp(-pow((t-22.6)/0.8,2))':ow=1440:oh=2560:c=black,fade=t=in:st=0:d=0.6:c=black"
# S2 · C2 orfanato (L3 + mitad L4) 19.52 s
segneg "$C2" $SG/s2.mp4 "405:720:0:250" 1.952 19.52 "$NEG" ""
# S3 · C3 mendicidad (mitad L4 + L5) 20.38 s — fuente 0–7.2 s, caída simulada (~12 s)
segneg "$C3" $SG/s3.mp4 "360:640:0:600" 2.831 20.38 "$NEG" \
  "rotate=angle='0.12*exp(-pow((t-12.0)/0.5,2))-0.05*exp(-pow((t-14.6)/0.8,2))':ow=1440:oh=2560:c=black"
# S4 · C4 el cruce (L6) 14.26 s
segneg "$C4" $SG/s4.mp4 "405:720:270:300" 1.426 14.26 "$NEG" ""
# S5 · C5 la mano (L7) 12.70 s — negativo más nítido en las manos; florece a blanco
segneg "$C5" $SG/s5.mp4 "405:720:300:250" 1.270 12.70 "$NEG5" \
  "fade=t=out:st=12.2:d=0.5:c=white"
# S6 · C6 los ojos se abren (L8) 15.14 s — de borroso/desaturado a COLOR pleno
if [ ! -f $SG/s6.mp4 ]; then
  ffmpeg -v error -i "$C6" -filter_complex "\
[0:v]scale=1440:2560:flags=lanczos,setpts=PTS*1.514,fps=24,trim=duration=15.14,format=yuv420p[base];\
[0:v]scale=1440:2560:flags=lanczos,setpts=PTS*1.514,fps=24,trim=duration=15.14,hue=s=0.25,gblur=sigma=10,format=yuv420p[mut];\
[mut][base]xfade=transition=fade:duration=1.6:offset=1.2,fade=t=in:st=0:d=0.5:c=white,crop=w='1440/(1.00+0.05*n/363)':h='2560/(1.00+0.05*n/363)':x='(iw-ow)/2':y='(ih-oh)/2',scale=720:1280:flags=lanczos,trim=duration=15.14,format=yuv420p[v]" \
  -map "[v]" $ENC $SG/s6.mp4 -y
  echo "ok s6"
fi
# S7 · tarjeta versículo + esperanza (borrador) 8 s
if [ ! -f $SG/s7.mp4 ]; then
  ffmpeg -v error -loop 1 -i build/tarjeta_cierre.png -vf \
   "scale=1440:2560:flags=lanczos,crop=w='1440/(1.00+0.03*n/192)':h='2560/(1.00+0.03*n/192)':x='(iw-ow)/2':y='(ih-oh)/2',scale=720:1280:flags=lanczos,fps=24,fade=t=in:st=0:d=0.6:c=black,fade=t=out:st=7.3:d=0.7:c=black,format=yuv420p" \
   -t 8 $ENC $SG/s7.mp4 -y
  echo "ok s7"
fi
# S8 · créditos rodantes sobre negro 12 s (el llamado L9 se monta aquí en el corte final)
if [ ! -f $SG/s8.mp4 ]; then
  ffmpeg -v error -f lavfi -i color=c=black:s=720x1280:r=24:d=12 -i build/creditos.png \
   -filter_complex "[0][1]overlay=0:'1280-236*n/24':format=auto,fade=t=in:st=0:d=0.5:c=black,format=yuv420p" \
   -t 12 $ENC $SG/s8.mp4 -y
  echo "ok s8"
fi

cat > $SG/lista.txt <<EOF
file 's1.mp4'
file 's2.mp4'
file 's3.mp4'
file 's4.mp4'
file 's5.mp4'
file 's6.mp4'
file 's7.mp4'
file 's8.mp4'
EOF
ffmpeg -v error -f concat -safe 0 -i $SG/lista.txt -c copy build/video_sin_audio.mp4 -y
echo "video_sin_audio: $(ffprobe -v error -show_entries format=duration -of csv=p=0 build/video_sin_audio.mp4) s"
