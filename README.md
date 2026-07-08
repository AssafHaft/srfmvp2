# SRF MVP2 — Infinite Video Looper for Smart TV Kiosks

A single-file, zero-dependency web player that loops a playlist of videos seamlessly and indefinitely on low-performance Smart TV stock browsers (primary target: Samsung Tizen). Built for 12+ hours of continuous daily operation on GitHub Pages static hosting.

## Files

| File | Purpose |
|------|---------|
| `index.html` | The entire player. All CSS and JS inline. Never needs editing for playlist changes. |
| `playlist.json` | The playlist and player settings. Edit this to change content. |
| `videos/` | Your MP4 files (you create this folder). |

## Deploying to GitHub Pages

1. Create a repository and add `index.html`, `playlist.json`, and a `videos/` folder containing your MP4s.
2. Repository **Settings → Pages → Source: Deploy from a branch**, branch `main`, folder `/ (root)`.
3. Open `https://<username>.github.io/<repo>/` in the TV browser and set it as the startup page.

**GitHub limits to respect:** individual files must stay under **100 MB**; keep the whole repo under ~1 GB. Encode accordingly (see below) or move videos to external hosting later — only `playlist.json` URLs would change.

## playlist.json reference

```json
{
  "fit": "contain",
  "reloadHours": 12,
  "videos": [
    "videos/clip1.mp4",
    "videos/clip2.mp4"
  ]
}
```

- **`videos`** (required) — ordered list of URLs, relative or absolute. Played in order, looping forever. A single-entry list uses native looping (zero-gap).
- **`fit`** — `"contain"` (letterboxed, default) or `"cover"` (fills screen, crops).
- **`reloadHours`** — the player silently reloads itself at the first video boundary after this many hours, resetting browser memory. `0` disables. Default 12.

The playlist is fetched with a cache-buster on every player start, so edits to `playlist.json` take effect on the next reload (at the latest, the next scheduled `reloadHours` reload) without touching the TV.

A plain array is also accepted: `["videos/a.mp4", "videos/b.mp4"]`.

## Encoding videos for Tizen

Stock TV browsers are picky. This profile is the safe choice — hardware-decoded on effectively every Samsung panel:

```
ffmpeg -i input.mov \
  -c:v libx264 -profile:v high -level 4.0 -pix_fmt yuv420p \
  -vf "scale=1920:1080:force_original_aspect_ratio=decrease,pad=1920:1080:(ow-iw)/2:(oh-ih)/2" \
  -r 30 -b:v 6M -maxrate 8M -bufsize 12M \
  -c:a aac -b:a 128k \
  -movflags +faststart \
  output.mp4
```

Key points: **H.264 High@4.0**, **yuv420p**, **1080p30 max**, **`+faststart`** (moves the index to the front of the file so playback and preloading start immediately — do not skip this), and moderate bitrate (6 Mbps is plenty for signage; lower bitrate = less strain on the TV's I/O and faster preloading).

Since playback is muted (required for autoplay), you can drop audio entirely with `-an` to shrink files further.

## How it stays stable for 12+ hours

- **Dual-buffer playback.** Two `<video>` elements alternate. While one plays, the next clip preloads into the other (deferred 3 s so it doesn't compete with the active clip's startup). At `ended`, roles swap instantly — no gap, no black frame.
- **Zero DOM churn.** The two elements are created once in static HTML and recycled forever. Nothing is ever added to or removed from the DOM.
- **Explicit buffer release.** After every swap, the retired element's source is detached (`removeAttribute('src')` + `load()`), forcing the media engine to drop its decoder and buffers before the next preload.
- **Watchdog.** A single 5-second interval detects a frozen video (no `currentTime` progress) and escalates: re-issue `play()` → reload the source and resume position → skip to the next clip. It also catches missed `ended` events, a known quirk of some TV engines.
- **Error self-healing.** An unplayable clip is skipped after 1.5 s. If every clip in the playlist fails consecutively (network/host outage), the player reloads itself and starts retrying the playlist fetch with backoff — it recovers unattended when connectivity returns.
- **Scheduled memory reset.** Once per `reloadHours`, the page reloads itself at a video boundary, clearing any slow leak inside the TV browser itself.
- **ES5 everywhere.** No `fetch`, no Promises, no arrow functions — runs on the Chromium 47-era engines in older Tizen sets.

## TV setup checklist (Samsung Tizen)

1. Disable the TV's sleep/eco timers (Settings → General → Eco Solution / Power and Energy Saving) so the panel doesn't blank.
2. In the browser, set the player URL as the homepage; some models restore the last page on power-on.
3. Playback is muted by design (browser autoplay policy). If autoplay is still blocked on first load, pressing any remote key starts playback.
4. Remote **Right arrow** skips to the next video — useful when testing a new playlist.

## Updating content

1. Add/replace MP4s in `videos/`, edit `playlist.json`, push to `main`.
2. GitHub Pages redeploys in ~1 minute.
3. TVs pick up the change at their next player reload (power cycle, or automatically within `reloadHours`).
