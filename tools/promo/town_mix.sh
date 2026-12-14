#!/usr/bin/env bash
# Mix + encode the "In this town" reel. Run after town_vo.py, town_audio.py and the frame capture.
#   bash tools/promo/town_mix.sh  -> output/hit95_reel_with_music.mp4, output/hit95_reel_voice_only.mp4
set -euo pipefail
# Music gain: the spec says 0.14 (~-18 dB), but "Numbers" is mastered at -16.5 LUFS, so 0.14 sat
# 22-25 dB under the voice. 0.24 puts the bed ~18 dB under the voice while it speaks.
MUSIC_GAIN=${MUSIC_GAIN:-0.24}
W=output/work; N=$(ls $W/frames/f*.jpg | wc -l)
DUR=$(python3 -c "print(f'{$N/60:.4f}')")
FADE=$(python3 -c "print(f'{$N/60-0.8:.4f}')")
echo "frames $N -> $DUR s"
# full mix: Adam VO + SFX + "Numbers" (looped, 40 Hz high-pass, 0.14, ducked under the voice, 0.8 s fade)
ffmpeg -v error -y -i $W/voice_processed.wav -i $W/sfx.wav -stream_loop -1 -i assets/numbers_temporex.mp3 -filter_complex "
[2:a]atrim=0:$DUR,asetpts=PTS-STARTPTS,aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,highpass=f=40,volume=$MUSIC_GAIN[m];
[0:a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,apad,atrim=0:$DUR,asplit=2[v][vsc];
[m][vsc]sidechaincompress=threshold=0.08:ratio=2:attack=20:release=300:makeup=1[md];
[md]afade=t=out:st=$FADE:d=0.8[mf];
[1:a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,apad,atrim=0:$DUR[s];
[v][s][mf]amix=inputs=3:normalize=0:duration=first,loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000[out]" \
  -map "[out]" -ar 48000 -ac 2 -c:a pcm_s16le $W/mix_music.wav
# backup: voice + SFX only
ffmpeg -v error -y -i $W/voice_processed.wav -i $W/sfx.wav -filter_complex "
[0:a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,apad,atrim=0:$DUR[v];
[1:a]aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo,apad,atrim=0:$DUR[s];
[v][s]amix=inputs=2:normalize=0:duration=first,loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000[out]" \
  -map "[out]" -ar 48000 -ac 2 -c:a pcm_s16le $W/mix_voice.wav
mkdir -p output
for pair in "mix_music:hit95_reel_with_music" "mix_voice:hit95_reel_voice_only"; do
  a=${pair%%:*}; o=${pair##*:}
  ffmpeg -v error -y -framerate 60 -i $W/frames/f%05d.jpg -i $W/$a.wav -map 0:v -map 1:a \
    -c:v libx264 -profile:v high -level 4.2 -pix_fmt yuv420p -r 60 -crf 18 -preset slow \
    -c:a aac -b:a 192k -ar 48000 -ac 2 -t $DUR -movflags +faststart output/$o.mp4
  echo "wrote output/$o.mp4"
done
