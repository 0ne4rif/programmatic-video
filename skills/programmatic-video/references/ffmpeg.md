# FFmpeg Recipes

Tested with: FFmpeg 7.x (amix `normalize` option requires FFmpeg 4.2+). Every recipe below except burned-in captions was executed against `ffmpeg -f lavfi` generated test media; the environment used to write this file had an FFmpeg build without libass, so the burned-in caption recipe is documented from current docs/known issues but not render-tested here — verify it with the contact-sheet check below before trusting it in a new environment.

Use FFmpeg for assembly work: trimming, stitching, overlays, audio, and captions. Default delivery flags: `-c:v libx264 -pix_fmt yuv420p -crf 18 -movflags +faststart`. Add `-preset veryfast` unless the user wants maximum quality.

## Low-res preview (before a full encode)
Keep audio — pacing can't be judged silently.
```bash
ffmpeg -i in.mp4 -vf scale=-2:480 -c:v libx264 -preset ultrafast -crf 32 -c:a aac -b:a 96k preview.mp4
```

## Trim
```bash
# Accurate (re-encodes)
ffmpeg -ss 00:00:05 -to 00:00:12 -i in.mp4 -c:v libx264 -crf 18 -preset veryfast -c:a aac out.mp4
# Fast (no re-encode, cuts snap to keyframes)
ffmpeg -ss 00:00:05 -to 00:00:12 -i in.mp4 -c copy out.mp4
```

## Concatenate
If clips share codec, resolution, and fps, `-c copy` is fastest:
```bash
# list.txt lines:  file 'a.mp4'
ffmpeg -f concat -safe 0 -i list.txt -c copy out.mp4
```
If they differ (resolution, fps, SAR, or audio sample rate), normalize each input in the filtergraph before concatenating — `-c copy` will fail or desync otherwise:
```bash
ffmpeg -i a.mp4 -i b.mp4 -filter_complex \
  "[0:v]scale=1280:720,setsar=1,fps=30[v0];[1:v]scale=1280:720,setsar=1,fps=30[v1]; \
   [0:a]aformat=sample_rates=48000:channel_layouts=stereo[a0];[1:a]aformat=sample_rates=48000:channel_layouts=stereo[a1]; \
   [v0][a0][v1][a1]concat=n=2:v=1:a=1[outv][outa]" \
  -map "[outv]" -map "[outa]" -c:v libx264 -pix_fmt yuv420p -c:a aac out.mp4
```

## Mux audio onto video
```bash
ffmpeg -i video.mp4 -i audio.mp3 -map 0:v -map 1:a -c:v copy -c:a aac -shortest out.mp4
```

### Video + separate voiceover + background music (3 inputs)
Lower the music, mix it with the voiceover, keep the video's own video stream:
```bash
ffmpeg -i video.mp4 -i vo.mp3 -i music.mp3 -filter_complex \
  "[2:a]volume=0.25[bg];[1:a][bg]amix=inputs=2:duration=first:normalize=0[a]" \
  -map 0:v -map "[a]" -c:v copy -c:a aac -shortest out.mp4
```
`normalize=0` is required — without it, `amix` divides every input's volume by the input count, so a quiet voiceover gets quieter for no reason.

### Proper ducking (lower music automatically under speech, instead of a fixed `volume=`)
```bash
ffmpeg -i music.mp3 -i vo.mp3 -filter_complex \
  "[1:a]asplit=2[vo1][vo2]; \
   [0:a][vo1]sidechaincompress=threshold=0.05:ratio=8:attack=20:release=300[ducked]; \
   [ducked][vo2]amix=inputs=2:duration=first:normalize=0[mix]" \
  -map 0:v -map "[mix]" -c:v copy -c:a aac -shortest out.mp4
```
`sidechaincompress` takes `[main][sidechain]`; compressing music keyed on the voiceover's level ducks it only while someone is talking. Tune `threshold`/`ratio` by ear; both inputs must share sample rate/format (`aformat` first if they don't).

## Overlay (logo or watermark, 80px from bottom-right)
```bash
ffmpeg -i video.mp4 -i logo.png -filter_complex "[0:v][1:v]overlay=W-w-80:H-h-80" -c:a copy out.mp4
```

## Reformat landscape to vertical (letterboxed)
```bash
ffmpeg -i in.mp4 -vf "scale=1080:1920:force_original_aspect_ratio=decrease,pad=1080:1920:(ow-iw)/2:(oh-ih)/2:color=black" out.mp4
```
For a center crop instead: `-vf "crop=ih*9/16:ih,scale=1080:1920"`.

## Captions

### Burned in
```bash
ffmpeg -i in.mp4 -vf "subtitles=captions.srt:force_style='FontName=Inter,FontSize=18,MarginV=57'" -c:a copy out.mp4
```
Requires an FFmpeg build with libass (`ffmpeg -version` lists `--enable-libass`; if `-vf subtitles=...` errors with "No such filter", your build lacks it).

**Safe-zone margin conversion:** `MarginV` is measured in the subtitle script's resolution, not video pixels. When burning a plain `.srt` (no `PlayResX`/`PlayResY` header), libass's ASS default is `PlayResY=288` regardless of the video's actual height — but a long-standing FFmpeg issue ([trac #10516](https://trac.ffmpeg.org/ticket/10516)) means some builds instead follow the video's pixel height directly, so the same `MarginV` value lands in different places on different FFmpeg builds. Don't trust either formula blindly:

1. Compute the scaled guess: `MarginV = target_px / (video_height / 288)`. For 1080×1920 keeping captions above the bottom `380px`: `380 / (1920/288) ≈ 57`.
2. Also try the direct-pixel guess: `MarginV = target_px` (`380`).
3. Render a still at a frame where the caption is visible, run `scripts/contact-sheet.sh`, and check which value actually clears the bottom `380px` on your FFmpeg build. Keep the one that works and note the FFmpeg version that required it.

### Soft track (toggleable in players)
Map both the video's streams and the subtitle file explicitly — a plain `-c copy` without `-map` can silently drop the subtitle:
```bash
ffmpeg -i in.mp4 -i captions.srt -map 0 -map 1 -c copy -c:s mov_text out.mp4
```

## Image sequence to video
```bash
ffmpeg -framerate 30 -i frame_%04d.png -c:v libx264 -pix_fmt yuv420p out.mp4
```

## Verify the result
Prefer `scripts/verify.sh out.mp4 --w 1920 --h 1080 --fps 30 --dur 15 --audio required` (pass/fail against expected values). For a manual check:
```bash
ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate,duration -of default=nw=1 out.mp4
```
