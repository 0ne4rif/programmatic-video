# FFmpeg Recipes

Tested with: FFmpeg 7.x (amix `normalize` option requires FFmpeg 4.2+)

Use FFmpeg for assembly work: trimming, stitching, overlays, audio, and captions. Default delivery flags: `-c:v libx264 -pix_fmt yuv420p -crf 18 -movflags +faststart`. Add `-preset veryfast` unless the user wants maximum quality.

## Low-res preview (before a full encode)
```bash
ffmpeg -i in.mp4 -vf scale=-2:480 -c:v libx264 -preset ultrafast -crf 32 -an preview.mp4
```

## Trim
```bash
# Accurate (re-encodes)
ffmpeg -ss 00:00:05 -to 00:00:12 -i in.mp4 -c:v libx264 -crf 18 -preset veryfast -c:a aac out.mp4
# Fast (no re-encode, cuts snap to keyframes)
ffmpeg -ss 00:00:05 -to 00:00:12 -i in.mp4 -c copy out.mp4
```

## Concatenate
Clips must share codec, resolution, and fps for `-c copy`.
```bash
# list.txt lines:  file 'a.mp4'
ffmpeg -f concat -safe 0 -i list.txt -c copy out.mp4
```
If they differ, re-encode with the `concat` filter or normalize each clip first.

## Mux audio onto video
```bash
ffmpeg -i video.mp4 -i audio.mp3 -map 0:v -map 1:a -c:v copy -c:a aac -shortest out.mp4
```
Lower background music under a voiceover: `-filter_complex "[1:a]volume=0.25[bg];[0:a][bg]amix=inputs=2:duration=first[a]" -map 0:v -map "[a]"`.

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
```bash
# Burned in
ffmpeg -i in.mp4 -vf "subtitles=captions.srt" -c:a copy out.mp4
# Soft track (toggleable in players)
ffmpeg -i in.mp4 -i captions.srt -c copy -c:s mov_text out.mp4
```

## Image sequence to video
```bash
ffmpeg -framerate 30 -i frame_%04d.png -c:v libx264 -pix_fmt yuv420p out.mp4
```

## Verify the result
```bash
ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate,duration -of default=nw=1 out.mp4
```
