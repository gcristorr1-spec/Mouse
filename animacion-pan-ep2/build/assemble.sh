#!/bin/bash
# Ensamblaje ep. 2 «la luz» — render por escenas desde el inicio, luego unión.
# Ventanas (voz medida con Whisper 5/5):
#   S1 0.0-4.5   (clip s1 5.5-10.0; re-corte limpio sin dientes)
#   S2 4.5-11.2  (clip s2b 0-6.67; regenerado sin dientes)
#   S3 11.2-15.1 (clip s3 0-3.87)
#   S4 15.1-22.4 (clip s4 0-7.32)
#   S5 22.4-30.0 (clip s5 0-7.64; voz 5.83 + cola con tarjeta final)
set -e
cd ~/workspace/animacion-pan/ep2
B=build
C=clips
A=audio
AMBIENTE=../audio/ambiente.mp3

mkseg() { # $1=clip $2=ss $3=t $4=out
  ffmpeg -y -v error -ss "$2" -t "$3" -i "$C/$1" -an \
    -vf "scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,fps=24,format=yuv420p" \
    -c:v libx264 -preset medium -crf 18 "$B/$4"
}
mkseg s1.mp4 5.5 4.5 seg1.mp4
mkseg s2b.mp4 0 6.67 seg2.mp4
mkseg s3.mp4 0 3.87 seg3.mp4
mkseg s4.mp4 0 7.32 seg4.mp4
mkseg s5.mp4 0 7.64 seg5.mp4

printf "file 'seg1.mp4'\nfile 'seg2.mp4'\nfile 'seg3.mp4'\nfile 'seg4.mp4'\nfile 'seg5.mp4'\n" > $B/concat.txt
ffmpeg -y -v error -f concat -safe 0 -i $B/concat.txt -c copy $B/base.mp4

# Tarjetas + subtítulos (ASS) sobre el video base
ffmpeg -y -v error -i $B/base.mp4 -i $B/card-versiculo.png -i $B/card-etimologia.png -i $B/card-final.png \
  -filter_complex "[0:v][1:v]overlay=0:0:enable='between(t,4.5,10.0)'[v1];[v1][2:v]overlay=0:0:enable='between(t,10.0,15.1)'[v2];[v2][3:v]overlay=0:0:enable='between(t,25.0,30.0)'[v3];[v3]subtitles=$B/subtitulos.ass[vout]" \
  -map "[vout]" -c:v libx264 -preset medium -crf 18 -pix_fmt yuv420p $B/video-con-texto.mp4

# Audio: voces en sus ventanas + ambiente bajo, normalizado a ~-14 LUFS
ffmpeg -y -v error \
  -i $A/voz-s1.mp3 -i $A/voz-s2.mp3 -i $A/voz-s3.mp3 -i $A/voz-s4.mp3 -i $A/voz-s5.mp3 \
  -i $AMBIENTE \
  -filter_complex "[0:a]adelay=0|0[v0];[1:a]adelay=4500|4500[v1];[2:a]adelay=11200|11200[v2];[3:a]adelay=15100|15100[v3];[4:a]adelay=22400|22400[v4];[5:a]atrim=0:30,volume=0.08[amb];[v0][v1][v2][v3][v4]amix=inputs=5:normalize=0[voz];[voz][amb]amix=inputs=2:normalize=0,apad=whole_dur=30,loudnorm=I=-14.5:TP=-1.0:LRA=11:linear=true[aout]" \
  -map "[aout]" -c:a aac -b:a 192k $B/audio-final.m4a

ffmpeg -y -v error -i $B/video-con-texto.mp4 -i $B/audio-final.m4a \
  -map 0:v -map 1:a -c:v copy -c:a copy -movflags +faststart $B/final-v1.mp4

# Versión WhatsApp 720x1280
ffmpeg -y -v error -i $B/final-v1.mp4 -vf "scale=720:1280" -c:v libx264 -preset medium -crf 21 -pix_fmt yuv420p -c:a copy -movflags +faststart $B/pan-whatsapp-v1.mp4

echo "=== VERIFICACIÓN ==="
for f in $B/final-v1.mp4 $B/pan-whatsapp-v1.mp4; do
  echo "-- $f"
  ffprobe -v error -show_entries format=duration,size -show_entries stream=codec_type,width,height -of default=noprint_wrappers=1 "$f"
  python3 -c "
import subprocess
r = subprocess.run(['ffprobe','-v','error','-show_entries','format_tags=major_brand','-of','csv=p=0','$f'],capture_output=True,text=True)
print('moov check: use -v trace if needed')
"
done
ffmpeg -y -v error -i $B/final-v1.mp4 -vn -ar 16000 -ac 1 /tmp/ep2-final-16k.wav
ffmpeg -i $B/final-v1.mp4 -af loudnorm=I=-14.5:TP=-1.0:LRA=11:print_format=json -f null - 2>&1 | grep -A12 "Parsed_loudnorm"
ls -la $B/final-v1.mp4 $B/pan-whatsapp-v1.mp4
