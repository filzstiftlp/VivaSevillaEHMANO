# Launcher for a small PC: scripts\play.ps1 -Safe fitted to a 6 GB card, four CPU threads and 24 GB
# of memory (GeForce GTX 1660, Core i3-8350K). Run it from a normal window, not as administrator.
#   scripts\play-min.ps1               the executable in victory.toml's game_dir
#   scripts\play-min.ps1 -Exe <path>   another one
# What differs from play.ps1 -Safe:
#   --console series-s          the title's small profile: less memory, 1920x1080 output drawn at 1280x720
#   VICTORY_TEXTURE_MAX         streamed textures capped at 256 px a side (the layer's own default: 1024,
#                               and less only once the card's memory is nearly full)
#   no VICTORY_TEXTURE_BUDGET_MB  the layer's own rule stays: no more host copies of textures once
#                               nine tenths of the card's memory are in use. With a fixed 2500 MB
#                               a 6 GB card filled (4.8 of 5.0 GB) and 5.6 GB more went to the PC's
#   -Fast                       play.ps1's newer ways instead of -Safe's (VICTORY_THIN and the rest):
#                               they want CPU threads to spare, so not on four; try it on twelve or more.
#                               It starts as many translating threads as the CPU has, eight at most
#   VICTORY_FRAME_INTERVAL_MS=0 no frame limit: the title's own 30 a second goes (-FrameIntervalMs 33.333
#                               puts it back). Under 15 a second the title's own clock runs slow either way
#   -Port                       the renderer patches the README lists (VICTORY_PORT_CONSTANTS, _DESCRIPTORS,
#                               _CBV, _GUARD, _JOURNAL): off there while they are tested, and never run on
#                               an NVIDIA card before
#   no VICTORY_CARD_AWAKE       it keeps an RX 7900 XTX's clocks up with a compute queue that never
#                               rests (crates\victory-gpu\src\host\awake.rs). On a GTX 1660 the
#                               driver took the device away (0x887A0006) after 3 to 14 minutes in
#                               three runs out of three with it, and not in 63 minutes without it
#   VICTORY_PIPELINE_BOOK=1     the pipelines a run creates are written down, for `victory warm --used`
#                               to make them between runs instead of while playing
# -Bare leaves out every switch of play.ps1 as well: the layer's own defaults, to find which switch
# a failure on this card comes with. Ray tracing and FSR 4K stay off.
param(
    [string]$Exe,
    # Empty: the Series S profile's own 1920x1080. A smaller output ends the title while it uses
    # FidelityFX, which Series S picks: its tables are for 1920x1080 only and it divides by zero
    # at +0x28f03e8 (crates\victory-loader\src\resolution.rs). With the title's own upscaler
    # (-Upscaler 6) 1280x720 runs, but skin is drawn black, and on four CPU threads the frame
    # rate in the world stays where it was: the card is not what sets it there.
    [ValidateSet('', '1280x720', '1664x936', '1920x1080')][string]$Output = '',
    [int]$TextureMax = 256,
    # 0: the layer's own rule (nine tenths of the card's memory). Otherwise a fixed limit, in MB.
    [int]$TextureBudgetMb = 0,
    [switch]$Fast,
    # The least a frame takes, in milliseconds: 0 for no limit, 33.333 for the title's own 30 a second.
    [double]$FrameIntervalMs = 0,
    [switch]$Port,
    # Empty: the title's own choice. 6: its own upscaler. 7: FidelityFX.
    [ValidateSet('', '6', '7')][string]$Upscaler = '',
    [switch]$Bare,
    [ValidateSet('diag', 'release')][string]$Build = 'diag',
    [hashtable]$More = @{}
)
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$victory = Join-Path $root "target\$Build\victory.exe"
if (-not (Test-Path -LiteralPath $victory)) { Write-Host "No $victory. Build it first (README.md)."; exit 1 }

if (-not $Exe) {
    # The game folder: VICTORY_GAME_DIR, else game_dir in victory.toml (VICTORY_CONFIG: another file).
    $dir = $env:VICTORY_GAME_DIR
    if (-not $dir) {
        $config = if ($env:VICTORY_CONFIG) { $env:VICTORY_CONFIG } else { Join-Path $root 'victory.toml' }
        if (Test-Path -LiteralPath $config) {
            $line = Select-String -LiteralPath $config -Encoding utf8 -Pattern "^\s*game_dir\s*=\s*'([^']+)'" |
                Select-Object -First 1
            if ($line) { $dir = $line.Matches[0].Groups[1].Value }
        }
    }
    if (-not $dir -or -not (Test-Path -LiteralPath $dir)) {
        Write-Host "No game folder: pass -Exe, or set game_dir in victory.toml (copy victory.example.toml)."
        exit 1
    }
    # The title's executable is the largest one there.
    $largest = Get-ChildItem -LiteralPath $dir -Filter '*.exe' -File | Sort-Object Length -Descending |
        Select-Object -First 1
    if (-not $largest) { Write-Host "No executable in $dir."; exit 1 }
    $Exe = $largest.FullName
}
if (-not (Test-Path -LiteralPath $Exe)) { Write-Host "No $Exe."; exit 1 }
$Exe = (Resolve-Path -LiteralPath $Exe).Path

$settings = @{}
if (-not $Bare) {
    $settings = @{
        # play.ps1's, but for VICTORY_CARD_AWAKE
        VICTORY_TEXTURE_NO_WAIT = '1'; VICTORY_RELAY = '2'; VICTORY_WIDE_BACK = '1'; VICTORY_CARD_REHASH_RUNS = '1'
        VICTORY_JOIN_COPIES = '1'; VICTORY_INDIRECT_WINDOW = '1'; VICTORY_RELAY_COPY = '1'; VICTORY_CARD_STEPS = '2'
        VICTORY_INDIRECT_BATCH = '2'; VICTORY_MAP_THREADS = '1'; VICTORY_TITLE_PRIORITIES = '0'
        VICTORY_SHOW_AFTER = '1'; VICTORY_AMBIENT = '0.8'
    }
    if ($Fast) {
        # play.ps1 without -Safe. The layer starts eight threads to translate the title's list calls,
        # for a CPU with threads to spare: here as many as this CPU has, eight at most.
        $settings.VICTORY_THIN = '1'; $settings.VICTORY_JOIN_PARTS = '8'; $settings.VICTORY_UPLOAD_AHEAD = '1'
        $settings.VICTORY_THIN_THREADS = "$([math]::Min(8, [Environment]::ProcessorCount))"
    } else {
        # play.ps1 -Safe
        $settings.VICTORY_UNDER_WIDE = '0'; $settings.VICTORY_LAND_ECHO = '0'
    }
}
# Which list a removed device stopped in (diagnostics builds).
$settings.VICTORY_D3D12_DRED = 'light'
# Every pipeline the title creates is written down, so that `victory warm --used` can make the ones
# a run drew with between runs: on four threads each one made while playing takes seconds, and
# the draws that wait for it are dropped meanwhile.
$settings.VICTORY_PIPELINE_BOOK = '1'
$settings.VICTORY_TEXTURE_MAX = "$TextureMax"
if ($TextureBudgetMb -gt 0) { $settings.VICTORY_TEXTURE_BUDGET_MB = "$TextureBudgetMb" }
$settings.VICTORY_FRAME_INTERVAL_MS = $FrameIntervalMs.ToString([Globalization.CultureInfo]::InvariantCulture)
if ($Port) {
    $settings.VICTORY_PORT_CONSTANTS = '1'; $settings.VICTORY_PORT_DESCRIPTORS = '1'; $settings.VICTORY_PORT_CBV = '1'
    $settings.VICTORY_PORT_GUARD = '1'; $settings.VICTORY_PORT_JOURNAL = '1'
}
if ($Output) { $settings.VICTORY_OUTPUT = $Output }
if ($Upscaler) { $settings.VICTORY_UPSCALER = $Upscaler }
foreach ($k in $More.Keys) { $settings[$k] = $More[$k] }

# (Other settings left over in this window go; where your files are stays.)
$paths = 'VICTORY_CONFIG', 'VICTORY_GAME_DIR', 'VICTORY_CACHE_DIR', 'VICTORY_DATA_DIR', 'VICTORY_FIDELITYFX_DIR'
foreach ($entry in @(Get-ChildItem Env:VICTORY_* | Where-Object { $_.Name -notin $paths })) {
    Remove-Item "Env:$($entry.Name)"
}
foreach ($k in $settings.Keys) { Set-Item "Env:$k" $settings[$k] }
# In the log, so that two runs can be told apart by what they were started with.
Write-Host ("play-min: " + (($settings.Keys | Sort-Object | ForEach-Object { "$_=$($settings[$_])" }) -join ' '))

Push-Location $root   # victory.toml is looked for here
try {
    # A process of its own, so that Windows can be told to put it ahead of everything else, once
    # the layer has set its own priority (above normal) at its start. The title goes back to
    # normal by itself while its window is not the one in front.
    $p = Start-Process -FilePath $victory -ArgumentList "run `"$Exe`" --execute --console series-s" -NoNewWindow -PassThru
    $null = $p.Handle   # or the exit code is not there to read afterwards
    Start-Sleep -Seconds 10
    try { if (-not $p.HasExited) { $p.PriorityClass = 'High' } } catch { Write-Host "Priority not raised: $($_.Exception.Message)" }
    $p.WaitForExit()
    exit $p.ExitCode
} finally { Pop-Location }
