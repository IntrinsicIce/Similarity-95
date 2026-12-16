#!/usr/bin/env bash
# Mix + mux one "In this town..." reel after vo.py, audio.py and render.js full: bash mix.sh <slug>
set -euo pipefail
SLUG=$1; O=output/town/$SLUG; W=$O/work; MUSIC=${MUSIC:-assets/numbers_temporex.mp3}; GAIN=${MUSIC_GAIN:-0.22}
DUR=$(ffprobe -v error -select_streams v:0 -show_entries stream=duration -of csv=p=0 $W/video.mp4)
FADE=$(python3 -c "print(f'{$DUR-0.8:.4f}')")
echo "video $DUR s"
# music drops from the story's "duck" cues: [t0, "duck", 1, 0, t1] -> volume to 0 with 0.2 s ramps
DUCK=$(python3 -c "
import json; c=[x for x in json.load(open('$W/cues.json')) if x[1]=='duck']
e='1'
for x in c:
    a,b=x[0],x[4]; e=f'({e})*(1-clip((t-{a})/0.2,0,1)*clip(({b}-t)/0.2,0,1))'
print(e)")
ffmpeg -v error -y -i $W/voice_processed.wav -i $W/sfx.wav -stream_loop -1 -i "$MUSIC" -filter_complex "
[2:a]atrim=0:$DUR,asetpts=PTS-STARTPTS,aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,highpass=f=40,volume=$GAIN,volume='$DUCK':eval=frame[m];
[0:a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,apad,atrim=0:$DUR,asplit=2[v][vsc];
[m][vsc]sidechaincompress=threshold=0.08:ratio=2.5:attack=20:release=300:makeup=1[md];
[md]afade=t=out:st=$FADE:d=0.8[mf];
[1:a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,apad,atrim=0:$DUR[s];
[v][s][mf]amix=inputs=3:normalize=0:duration=first,loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000,alimiter=limit=0.72:attack=2:release=40:level=disabled[out]" \
  -map "[out]" -ar 48000 -ac 2 -c:a pcm_s16le $W/mix_music.wav
ffmpeg -v error -y -i $W/voice_processed.wav -i $W/sfx.wav -filter_complex "
[0:a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,apad,atrim=0:$DUR[v];
[1:a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,apad,atrim=0:$DUR[s];
[v][s]amix=inputs=2:normalize=0:duration=first,loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000,alimiter=limit=0.72:attack=2:release=40:level=disabled[out]" \
  -map "[out]" -ar 48000 -ac 2 -c:a pcm_s16le $W/mix_voice.wav
for pair in "mix_music:${SLUG}_with_music" "mix_voice:${SLUG}_voice_only"; do
  a=${pair%%:*}; o=${pair##*:}
  ffmpeg -v error -y -i $W/video.mp4 -i $W/$a.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 192k -ar 48000 -ac 2 -t $DUR -movflags +faststart $O/$o.mp4
  echo "wrote $O/$o.mp4"
done
