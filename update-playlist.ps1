# Rebuilds playlist.json from whatever video files are in the videos/ folder.
# Keeps the existing "fit" and "reloadHours" settings. Double-click
# update-playlist.bat to run this.

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$videosDir = Join-Path $root 'videos'
$playlistPath = Join-Path $root 'playlist.json'

# Settings carried over from the current playlist (defaults if missing)
$fit = 'cover'
$reloadHours = 12
if (Test-Path $playlistPath) {
    try {
        $existing = Get-Content $playlistPath -Raw | ConvertFrom-Json
        if ($existing.fit) { $fit = $existing.fit }
        if ($existing.reloadHours) { $reloadHours = $existing.reloadHours }
    } catch {
        Write-Host "Warning: could not parse existing playlist.json, using defaults." -ForegroundColor Yellow
    }
}

$extensions = @('.mp4', '.webm', '.m4v', '.mov', '.ogv')
$files = Get-ChildItem $videosDir -File |
    Where-Object { $extensions -contains $_.Extension.ToLower() } |
    Sort-Object { [regex]::Replace($_.Name, '\d+', { $args[0].Value.PadLeft(10, '0') }) }

if ($files.Count -eq 0) {
    Write-Host "No video files found in $videosDir - playlist.json NOT changed." -ForegroundColor Red
    exit 1
}

$videoList = @($files | ForEach-Object { "videos/$($_.Name)" })

# Build JSON by hand so the formatting stays clean and stable
$lines = @('{')
$lines += "  `"fit`": `"$fit`","
$lines += "  `"reloadHours`": $reloadHours,"
$lines += '  "videos": ['
for ($i = 0; $i -lt $videoList.Count; $i++) {
    $comma = if ($i -lt $videoList.Count - 1) { ',' } else { '' }
    $lines += "    `"$($videoList[$i])`"$comma"
}
$lines += '  ]'
$lines += '}'
$json = ($lines -join "`n") + "`n"

# UTF-8 without BOM so browsers parse it cleanly
[System.IO.File]::WriteAllText($playlistPath, $json, (New-Object System.Text.UTF8Encoding($false)))

Write-Host ""
Write-Host "playlist.json updated with $($videoList.Count) video(s):" -ForegroundColor Green
$videoList | ForEach-Object { Write-Host "  $_" }
