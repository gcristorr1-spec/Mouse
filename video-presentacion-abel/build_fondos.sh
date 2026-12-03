#!/bin/bash
set -e
TRAMA=assets/halftone_lines.png
build() { # $1 clip $2 salida $3 duracion $4 extra_eq
  ffmpeg -y -v error -i "$1" -loop 1 -i "$TRAMA" -filter_complex "
[0:v]split[a][b];[b]reverse[br];[a][br]concat=n=2:v=1[pp];
[pp]loop=loop=-1:size=480:start=0,fps=30,trim=end_frame=$(( $3 * 30 )),setpts=N/(30*TB),
scale=1440:2560,zoompan=z='1+0.05*on/($3*30)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=1:s=720x1280:fps=30[bg];
[1:v]scale=720:1280,format=rgba,colorchannelmixer=aa=0.12[tr];
[bg][tr]overlay=0:0,vignette=PI/5,eq=brightness='0.03*sin(2*PI*t/12)':eval=frame$4,format=yuv420p[v]" \
  -map "[v]" -an -c:v libx264 -crf 17 -preset medium -r 30 "$2"
}
build clips/media-generation-abel-c1-amanecer-0-302b4e67-d1bf-4213-8567-d2c64ae1df43.mp4 fondos/s1.mp4 8 ""
build clips/media-generation-abel-c2-edificio-0-fa31d11f-32cf-4155-9cf4-6d4b7985da04.mp4 fondos/s2.mp4 18 ""
build clips/media-generation-abel-c3-escritorio-0-83386b4f-1c5b-4951-a7e1-4dd79bf40ba7.mp4 fondos/s3.mp4 17 ""
build clips/media-generation-abel-c4-mensaje-0-c9dda619-f354-43c9-a481-e78a4d5d72d1.mp4 fondos/s4.mp4 14 ""
build clips/media-generation-abel-c5-amanecer-camino-0-182a0669-ae1b-4a9e-a6d9-9e33ce407fb3.mp4 fondos/s5.mp4 9 ""
build clips/media-generation-abel-c5-amanecer-camino-0-182a0669-ae1b-4a9e-a6d9-9e33ce407fb3.mp4 fondos/s6.mp4 4 ",eq=brightness=-0.22:contrast=1.05"
# extraer loops de Abel a PNG
mkdir -p abel_frames/trabajando abel_frames/creando
ffmpeg -y -v error -i rostro/abel-trabajando.mp4 abel_frames/trabajando/f%03d.png
ffmpeg -y -v error -i rostro/abel-creando.mp4 abel_frames/creando/f%03d.png
echo FONDOS_OK
