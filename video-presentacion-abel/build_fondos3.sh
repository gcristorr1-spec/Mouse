#!/bin/bash
set -e
TRAMA=assets/halftone_lines.png
pp() { # $1 clip $2 pp_out
  ffmpeg -y -v error -i "$1" -filter_complex "[0:v]split[a][b];[b]reverse[br];[a][br]concat=n=2:v=1,format=yuv420p[v]" -map "[v]" -an -c:v libx264 -crf 14 -preset fast "$2"
}
fin() { # $1 pp $2 out $3 dur $4 extra
  ffmpeg -y -v error -stream_loop -1 -i "$1" -loop 1 -i "$TRAMA" -filter_complex "
[0:v]fps=30,scale=720:1280[bg];
[1:v]scale=720:1280,format=rgba,colorchannelmixer=aa=0.12[tr];
[bg][tr]overlay=0:0,vignette=PI/5,eq=brightness='0.03*sin(2*PI*t/12)':eval=frame$4,format=yuv420p[v]" \
  -map "[v]" -an -t "$3" -r 30 -c:v libx264 -crf 17 -preset fast "$2"
}
C1=clips/media-generation-abel-c1-amanecer-0-302b4e67-d1bf-4213-8567-d2c64ae1df43.mp4
C2=clips/media-generation-abel-c2-edificio-0-fa31d11f-32cf-4155-9cf4-6d4b7985da04.mp4
C3=clips/media-generation-abel-c3-escritorio-0-83386b4f-1c5b-4951-a7e1-4dd79bf40ba7.mp4
C4=clips/media-generation-abel-c4-mensaje-0-c9dda619-f354-43c9-a481-e78a4d5d72d1.mp4
C5=clips/media-generation-abel-c5-amanecer-camino-0-182a0669-ae1b-4a9e-a6d9-9e33ce407fb3.mp4
for c in 1 2 3 4 5; do eval pp \$C$c fondos/pp$c.mp4; done
fin fondos/pp1.mp4 fondos/s1.mp4 8 ""
fin fondos/pp2.mp4 fondos/s2.mp4 18 ""
fin fondos/pp3.mp4 fondos/s3.mp4 17 ""
fin fondos/pp4.mp4 fondos/s4.mp4 14 ""
fin fondos/pp5.mp4 fondos/s5.mp4 9 ""
fin fondos/pp5.mp4 fondos/s6.mp4 4 ",eq=brightness=-0.22:contrast=1.05"
mkdir -p abel_frames/trabajando abel_frames/creando
ffmpeg -y -v error -i rostro/abel-trabajando.mp4 abel_frames/trabajando/f%03d.png
ffmpeg -y -v error -i rostro/abel-creando.mp4 abel_frames/creando/f%03d.png
echo FONDOS3_OK
