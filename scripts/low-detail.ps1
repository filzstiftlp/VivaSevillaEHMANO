# Lowers the title's own detail settings for a 6 GB card and few CPU threads. They are in the
# title's storage on this PC (settings.xml, which it writes at its first start), not in this
# repository: run the title once, close it, then run this. The file as it was is kept beside it
# (settings.xml.original), and -Restore puts it back.
#   scripts\low-detail.ps1
# Set after a run on a GTX 1660 in which the card's own memory was full (4.8 of 5.0 GB, and
# 5.6 GB more in the PC's) and scenes of 5,000 draws went at 2.7 fps with the card half idle.
# One run with it since: the title kept the file, the draws a frame did not go down, and scenes
# of 5,950 went at 2.8 to 3.0 fps. Which of these values it applies is not known.
param([switch]$Restore)
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
# Where the title's storage is: VICTORY_DATA_DIR, else data_dir in victory.toml, else the default.
$data = $env:VICTORY_DATA_DIR
if (-not $data) {
    $config = if ($env:VICTORY_CONFIG) { $env:VICTORY_CONFIG } else { Join-Path $root 'victory.toml' }
    if (Test-Path -LiteralPath $config) {
        $line = Select-String -LiteralPath $config -Encoding utf8 -Pattern "^\s*data_dir\s*=\s*'([^']+)'" |
            Select-Object -First 1
        if ($line) { $data = $line.Matches[0].Groups[1].Value }
    }
}
if (-not $data) { $data = Join-Path $env:LOCALAPPDATA 'victory\data' }
$files = @(Get-ChildItem -LiteralPath $data -Recurse -File -Filter 'settings.xml' -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -like '*\storage\settings\settings.xml' })
if (-not $files) { Write-Host "No settings.xml under $data. Run the title once first."; exit 1 }

# Fewer and nearer details, smaller textures, and the passes a picture can do without.
$values = [ordered]@{
    lodScale = '0.600000'; grassLod = '0.400000'; texLodScale_Global = '2.000000'; manualMipBias = '0.000000'
    motionBlur = 'false'; shadowParticleShadows = 'false'; sharpenEnabled = 'false'
    ssroSampleCount = '1'; waterReflectionSSR = 'false'
}
foreach ($file in $files) {
    $original = "$($file.FullName).original"
    if ($Restore) {
        if (Test-Path -LiteralPath $original) {
            Copy-Item -LiteralPath $original -Destination $file.FullName -Force
            Write-Host "Restored $($file.FullName)"
        } else { Write-Host "No $original to restore." }
        continue
    }
    if (-not (Test-Path -LiteralPath $original)) { Copy-Item -LiteralPath $file.FullName -Destination $original }
    $text = [IO.File]::ReadAllText($file.FullName)
    foreach ($name in $values.Keys) {
        $pattern = "<$name value=`"[^`"]*`" />"
        if ($text -match $pattern) {
            $text = [regex]::Replace($text, $pattern, "<$name value=`"$($values[$name])`" />")
        } else { Write-Host "$name is not in $($file.Name): left alone" }
    }
    [IO.File]::WriteAllText($file.FullName, $text, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "Set in $($file.FullName): $(($values.Keys | ForEach-Object { "$_=$($values[$_])" }) -join ' ')"
}
